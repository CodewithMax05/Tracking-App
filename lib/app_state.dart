import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:usage_collector/usage_collector.dart';

import 'data/database.dart';
import 'data/achievement_repository.dart';
import 'data/harvester.dart';
import 'data/rewards.dart';
import 'data/insights_repository.dart';
import 'data/pipeline.dart';
import 'data/quests.dart';
import 'data/stats_repository.dart';
import 'data/year_review_repository.dart';
import 'security/app_lock.dart';
import 'ui/app_icon.dart';
import 'util/categories.dart';
import 'util/days.dart';
import 'usage/period.dart';
import 'usage/period_stats.dart';
import 'usage/shop.dart';

/// Zentraler Zustand der App: Berechtigung, Datensammlung und der gewählte
/// Zeitraum. Die Bildschirme hören per [ListenableBuilder] darauf.
class AppState extends ChangeNotifier {
  final AppDatabase db;
  final UsageCollector collector;
  late final Harvester _harvester = Harvester(db, collector);
  late final StatsRepository stats = StatsRepository(db);
  late final IconCache icons = IconCache(collector);
  late final InsightsRepository _insights = InsightsRepository(db);
  final AppLock lock;
  final SystemChannel system;

  /// Solange die App offen ist, so oft neu sammeln (null = aus, z. B. in
  /// Tests). Dadurch laufen Zeiten, XP und Erfolge live mit.
  final Duration? autoRefresh;
  Timer? _autoTimer;

  AppState(
    this.db, {
    this.autoRefresh,
    this.collector = const UsageCollector(),
    AppLock? lock,
    this.system = const SystemChannel(),
  }) : lock = lock ?? AppLock();

  // ---------- App-Sperre ----------

  /// Wählbare Zeiten, nach denen im Hintergrund wieder gesperrt wird.
  static const lockDelays = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(hours: 1),
  ];

  /// Nach so langer Zeit im Hintergrund wird wieder gesperrt.
  Duration lockDelay = const Duration(seconds: 30);

  /// Darf die Medienerkennung laufen (Benachrichtigungszugriff)?
  bool mediaAccess = false;

  /// Einrichtung beim ersten Start abgeschlossen?
  bool onboardingDone = false;

  /// Rundgang nach der Einrichtung gesehen?
  bool tourDone = true;

  /// Die Datenbank ließ sich beim Start nicht öffnen (z. B. Umbau nach
  /// einem Update fehlgeschlagen). Die Shell zeigt dann eine Fehlerseite
  /// statt still hängen zu bleiben.
  String? startupError;

  bool lockEnabled = false;
  bool locked = false;
  bool _lockLoaded = false;
  bool _authenticating = false;
  DateTime? _backgroundSince;

  // ---------- Auswertung (M4) ----------

  InsightsData? insights;
  AchievementsData? achievements;

  /// Cookies, Shop, Ausrüstung
  RewardsData rewards = const RewardsData();

  /// Tagesaufgaben von heute
  QuestDay? quests;

  /// Zu feierndes Level (null = nichts zu feiern), die Cookies dafür und
  /// das Level davor.
  (int, int, int)? pendingLevelUp;

  /// Klänge bei Level-Aufstieg und Abholen
  bool soundsOn = true;

  /// Jahr, dessen Rückblick nach Silvester fertig gespeichert, aber noch
  /// nicht angesehen wurde (Markierung wie bei Erfolgen zum Abholen)
  int? newReviewYear;
  Map<String, int> limits = {};

  /// Limit-Sperre: Apps nach Erreichen des Tageslimits sperren
  BlockStatus block = const BlockStatus();

  /// Tageslimits einzelner Apps (ohne Gesamtlimit)
  Map<String, int> get appLimits => {
    for (final e in limits.entries)
      if (e.key != totalLimitKey) e.key: e.value,
  };
  bool notificationsEnabled = true;

  bool? hasPermission;
  bool loading = false;
  String? error;

  /// Wird nach jeder Sammlung erhöht, damit Detailseiten neu laden.
  int revision = 0;

  PeriodKind kind = PeriodKind.day;
  Period period = Period.containing(PeriodKind.day, DateTime.now());
  PeriodData? data;
  Map<String, AppInfo> apps = {};

  /// App-Zeit pro Tag (dayKey), für die Zeitleiste.
  Map<int, Duration> dayTotals = {};
  DateTime? oldest;

  /// Zeigt der Zeitraum "heute"? Dann springt er nach Mitternacht mit.
  bool _followsNow = true;

  /// Tag, an dem die App zuletzt in den Hintergrund ging. Ist beim Öffnen
  /// ein neuer Tag, zeigt die App wieder "heute", auch wenn man vorher in
  /// einem alten Zeitraum war.
  int? _pausedDay;

  String label(String pkg) => switch (pkg) {
    'android' => apps[pkg]?.label ?? 'Android-System',
    'uid:removed' => 'Deinstallierte Apps',
    'uid:tethering' => 'Hotspot / Tethering',
    totalLimitKey => 'Alle Apps zusammen',
    _ => apps[pkg]?.label ?? pkg,
  };
  bool isLauncher(String pkg) => apps[pkg]?.isLauncher ?? false;

  /// Vom Nutzer gewählte Kategorien (überschreiben die automatische).
  Map<String, int> categoryChoices = {};

  int category(String pkg) => resolveCategory(pkg, apps[pkg], userChoice: categoryChoices[pkg]);

  bool hasCategoryChoice(String pkg) => categoryChoices.containsKey(pkg);

  /// Kategorie selbst wählen; null = automatisch.
  Future<void> setCategory(String pkg, int? category) async {
    await db.setCategoryChoice(pkg, category);
    categoryChoices = await db.categoryChoicesMap();
    notifyListeners();
  }

  /// App geht in den Hintergrund (für die App-Sperre).
  void paused() {
    if (_authenticating) return;
    _autoTimer?.cancel();
    _autoTimer = null;
    _backgroundSince ??= DateTime.now();
    _pausedDay = dayKey(DateTime.now());
  }

  /// Bei der Rückkehr in die App: Ist die Sperrzeit abgelaufen, sofort
  /// (synchron) sperren. So kann die Shell offene Unterseiten schließen,
  /// bevor sie noch einmal zu sehen sind. Gibt zurück, ob gesperrt ist.
  bool relockIfDue() {
    if (_lockLoaded &&
        !_authenticating &&
        lockEnabled &&
        _backgroundSince != null &&
        DateTime.now().difference(_backgroundSince!) >= lockDelay) {
      locked = true;
    }
    return locked;
  }

  /// Einstellungen beim Start laden (wirft, wenn die Datenbank kaputt ist).
  Future<void> _loadStartup() async {
    onboardingDone = await db.getMeta('onboardingDone') == '1';
    // Wer die Einrichtung schon vor dem Rundgang-Update hatte, sieht ihn einmal
    tourDone = await db.getMeta('tourDone') == '1';
    lockEnabled = await db.getMeta('appLock') == '1';
    final delay = int.tryParse(await db.getMeta('appLockDelay') ?? '');
    // Nur bekannte Werte übernehmen (früher gab es auch "Sofort")
    if (delay != null && lockDelays.contains(Duration(seconds: delay))) {
      lockDelay = Duration(seconds: delay);
    }
    locked = lockEnabled;
    await system.setSecureScreen(lockEnabled);
    // Den früheren Testmodus gibt es nicht mehr: übrig gebliebene
    // Testdaten (Test-Cookies, Freischaltungen) einmalig entfernen
    if (await removeTestModeLeftovers(db, DateTime.now())) {
      await _afterRewardChange();
      await system.setLauncherIcon(rewards.appIcon.split(':').last);
    }
  }

  /// Beim Start und bei jeder Rückkehr in die App.
  Future<void> resume() async {
    if (_authenticating) return;
    if (!_lockLoaded) {
      _lockLoaded = true;
      try {
        await _loadStartup();
        startupError = null;
      } catch (e) {
        _lockLoaded = false; // beim nächsten Öffnen erneut versuchen
        startupError = '$e';
        notifyListeners();
        return;
      }
    } else {
      relockIfDue();
    }
    _backgroundSince = null;
    final ok = await collector.hasPermission();
    final every = autoRefresh;
    if (ok && every != null) {
      _autoTimer?.cancel();
      _autoTimer = Timer.periodic(every, (_) {
        if (!locked) refresh();
      });
    }
    hasPermission = ok;
    notifyListeners();
    if (!ok) return;
    final now = DateTime.now();
    if (_pausedDay != null && _pausedDay != dayKey(now)) _followsNow = true;
    _pausedDay = null;
    if (_followsNow) period = Period.containing(kind, now);
    await refresh();
    // Sperr-Dienst sicher laufen lassen (z. B. nach Neustart oder wenn die
    // Overlay-Freigabe gerade erteilt wurde)
    await _refreshBlock(sync: true);
  }

  /// Neue Events holen, Tageswerte berechnen, Zeitraum neu laden.
  Future<HarvestResult?> refresh() async {
    if (loading) return null;
    loading = true;
    error = null;
    notifyListeners();
    try {
      // Über Mitternacht offen geblieben: "heute" springt mit
      final now0 = DateTime.now();
      if (_followsNow && !period.contains(now0)) period = Period.containing(kind, now0);
      final result = await _harvester.run(source: 'App');
      AchievementsData? ach;
      if (result != null) {
        final now = DateTime.now();
        await checkLimits(db, collector, now);
        (ach, _) = await afterHarvest(db, collector, now);
      }
      revision++;
      await _load(computed: ach);
      return result;
    } catch (e) {
      error = e.toString();
      return null;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  int _loadId = 0;

  /// Alles neu laden. [computed] = gerade berechnete Erfolge (spart die
  /// teure Neuberechnung).
  Future<void> _load({AchievementsData? computed}) async {
    // Schnelles Weiterblättern: nur das Ergebnis des letzten Aufrufs zählt
    final id = ++_loadId;
    final p = period;
    final now = DateTime.now();
    final newApps = await db.appInfos();
    final allDays = await db.select(db.dailyStats).get();
    final newChoices = await db.categoryChoicesMap();
    final newOldest = await db.oldestEvent();
    final newData = await stats.load(p, now: now);
    final newInsights = await _insights.load(now);
    final newLimits = await db.limits();
    final newAchievements = computed ?? await AchievementRepository(db).load(now: now);
    final newRewards = await loadRewards(db, now);
    final newQuests = await loadQuests(db, now);
    final levelSeen = int.tryParse(await db.getMeta('levelSeen') ?? '');
    final sounds = await db.getMeta('soundsOn') != '0';
    final lastYear = now.year - 1;
    final savedReview = await db.getMeta(yearReviewKey(lastYear));
    final reviewSeen = await db.getMeta(yearReviewSeenKey(lastYear));
    final newReview = savedReview != null && savedReview != 'none' && reviewSeen == null
        ? lastYear
        : null;
    final notif = await collector.notificationsEnabled();
    final media = await collector.mediaAccessGranted();
    if (id != _loadId) return;
    insights = newInsights;
    achievements = newAchievements;
    rewards = newRewards;
    quests = newQuests;
    soundsOn = sounds;
    newReviewYear = newReview;
    // Neues Level seit dem letzten Mal? Dann feiern (auch wenn es im
    // Hintergrund erreicht wurde)
    final level = newAchievements.level.$1;
    if (levelSeen != null && level > levelSeen && pendingLevelUp == null) {
      var cookies = 0;
      for (var l = levelSeen + 1; l <= level; l++) {
        cookies += levelCookies(l);
      }
      pendingLevelUp = (level, cookies, levelSeen);
    }
    limits = newLimits;
    notificationsEnabled = notif;
    mediaAccess = media;
    apps = newApps;
    dayTotals = {for (final d in allDays) d.dayKey: Duration(milliseconds: d.appTimeMs)};
    categoryChoices = newChoices;
    oldest = newOldest;
    data = newData;
    icons.ensure({...newData.apps.map((a) => a.package), ...newData.network.map((n) => n.package)});
    notifyListeners();
  }

  bool get canGoBack => oldest != null && period.start.isAfter(oldest!);
  bool get canGoForward =>
      !period.contains(DateTime.now()) && period.start.isBefore(DateTime.now());

  Future<void> setKind(PeriodKind k) async {
    if (k == kind) return;
    // Bisher "heute" → jetzt "diese Woche"; sonst den Zeitraum um den
    // bisherigen Anfang herum zeigen
    final anchor = _followsNow ? DateTime.now() : period.start;
    kind = k;
    await _show(Period.containing(k, anchor));
  }

  Future<void> shift(int delta) => _show(period.shift(delta));

  /// Direkt zu einem Zeitraum springen (Zeitleiste).
  Future<void> jumpTo(Period p) => _show(p);

  /// Zurück zum aktuellen Tag / zur aktuellen Woche / ...
  Future<void> goToNow() => _show(Period.containing(kind, DateTime.now()));

  /// Summe der App-Zeit in einem Zeitraum.
  Duration periodTotal(Period p) {
    var sum = Duration.zero;
    for (final d in p.days) {
      sum += dayTotals[dayKey(d)] ?? Duration.zero;
    }
    return sum;
  }

  /// Wechselt in die Monatsansicht für den Monat von [day].
  Future<void> openMonth(DateTime day) async {
    kind = PeriodKind.month;
    await _show(Period.containing(PeriodKind.month, day));
  }

  /// Wechselt in die Tagesansicht für [day].
  Future<void> openDay(DateTime day) async {
    kind = PeriodKind.day;
    await _show(Period.containing(PeriodKind.day, day));
  }

  Future<void> _show(Period p) async {
    period = p;
    _followsNow = p.contains(DateTime.now());
    notifyListeners();
    await _loadPeriod();
  }

  /// Nur den gewählten Zeitraum laden (beim Blättern; Erfolge, Cookies
  /// usw. ändern sich dabei nicht).
  Future<void> _loadPeriod() async {
    final id = ++_loadId;
    final newData = await stats.load(period, now: DateTime.now());
    if (id != _loadId) return;
    data = newData;
    icons.ensure({...newData.apps.map((a) => a.package), ...newData.network.map((n) => n.package)});
    notifyListeners();
  }

  /// System-Dialog zum Entsperren.
  Future<void> unlock() async {
    if (_authenticating) return;
    _authenticating = true;
    try {
      final ok = await lock.authenticate('GetAddicted entsperren');
      if (ok) {
        locked = false;
        notifyListeners();
      }
    } finally {
      _authenticating = false;
    }
  }

  /// App-Sperre ein-/ausschalten. Gibt eine Fehlermeldung zurück oder null.
  Future<String?> setLockEnabled(bool enabled) async {
    if (enabled) {
      if (!await lock.isSupported()) {
        return 'Dein Gerät hat keine Displaysperre. Richte zuerst in den '
            'Android-Einstellungen eine PIN, ein Muster oder einen Fingerabdruck ein.';
      }
      _authenticating = true;
      try {
        // Einmal bestätigen, damit man sich nicht selbst aussperrt
        if (!await lock.authenticate('App-Sperre einschalten')) return 'Nicht bestätigt.';
      } finally {
        _authenticating = false;
      }
    }
    await db.setMeta('appLock', enabled ? '1' : '0');
    await system.setSecureScreen(enabled);
    lockEnabled = enabled;
    notifyListeners();
    return null;
  }

  Future<void> setLockDelay(Duration d) async {
    lockDelay = d;
    await db.setMeta('appLockDelay', '${d.inSeconds}');
    notifyListeners();
  }

  /// Berechtigungen neu prüfen (Einrichtung, Rückkehr aus Einstellungen).
  Future<void> refreshPermissions() async {
    hasPermission = await collector.hasPermission();
    notificationsEnabled = await collector.notificationsEnabled();
    mediaAccess = await collector.mediaAccessGranted();
    notifyListeners();
  }

  Future<void> finishOnboarding() async {
    await db.setMeta('onboardingDone', '1');
    onboardingDone = true;
    tourDone = await db.getMeta('tourDone') == '1';
    notifyListeners();
    await refresh();
  }

  Future<void> finishTour() async {
    await db.setMeta('tourDone', '1');
    tourDone = true;
    notifyListeners();
  }

  /// Rundgang erneut zeigen (Einstellungen). Startet in der Übersicht.
  void replayTour() {
    tourDone = false;
    notifyListeners();
  }

  // ---------- Cookies & Shop ----------

  /// Aktuelles Level (für Shop-Freigaben).
  int get level => achievements?.level.$1 ?? 1;

  bool get shopOpen => level >= shopUnlockLevel;

  /// Aktuelles Farbthema
  ShopItem get themeItem => shopItem(rewards.theme) ?? shopItem(defaultTheme)!;

  /// Läuft gerade eine goldene Stunde? Dann bis wann (sonst null).
  DateTime? get goldenUntil => rewards.goldenAt(DateTime.now())?.end;
  bool get goldenNow => goldenUntil != null;

  /// Gibt es etwas abzuholen (Erfolge oder Tagesaufgaben)?
  bool get hasClaimable =>
      (achievements?.unclaimed.isNotEmpty ?? false) || (quests?.claimable ?? 0) > 0;

  Future<void> dismissLevelUp() async {
    final l = pendingLevelUp;
    pendingLevelUp = null;
    if (l != null) await db.setMeta('levelSeen', '${l.$1}');
    notifyListeners();
  }

  /// Klang abspielen, passend zum gewählten Ton-Paket.
  Future<void> sound(String name) async {
    if (!soundsOn) return;
    final pack = rewards.sounds == 'sounds:retro' ? 'retro_' : '';
    await system.playSound('$pack$name');
  }

  Future<void> setSounds(bool on) async {
    soundsOn = on;
    await db.setMeta('soundsOn', on ? '1' : '0');
    notifyListeners();
  }

  /// Eine Erfolgsstufe abholen; gibt die Cookies zurück.
  Future<int> claim(String id, int tier) async {
    final c = await claimTier(db, id, tier, DateTime.now());
    if (c > 0) {
      await sound('coin');
      await _afterRewardChange();
    }
    return c;
  }

  /// Alle offenen Stufen eines Erfolgs abholen.
  Future<int> claimAchievement(String id) async {
    final now = DateTime.now();
    var c = 0;
    for (final key in await db.unclaimedAchievements()) {
      final [kid, tier] = key.split('#');
      if (kid == id) c += await claimTier(db, id, int.parse(tier), now);
    }
    if (c > 0) {
      await sound('coin');
      await _afterRewardChange();
    }
    return c;
  }

  /// Tagesaufgabe abholen ([id] = "all" für den Bonus).
  Future<int> claimQuestReward(String id) async {
    final c = await claimQuest(db, DateTime.now(), id, DateTime.now());
    if (c > 0) {
      await sound('coin');
      await _afterRewardChange();
    }
    return c;
  }

  /// Jahresrückblick bis zum Ende angesehen: schaltet eine Belohnung frei.
  /// Fertigen Rückblick geöffnet: Markierung entfernen.
  Future<void> markReviewOpened(int year) async {
    if (newReviewYear != year) return;
    await db.setMeta(yearReviewSeenKey(year), '${DateTime.now().millisecondsSinceEpoch}');
    newReviewYear = null;
    notifyListeners();
  }

  Future<void> markReviewSeen() async {
    if (await db.getMeta('reviewSeen') != null) return;
    await db.setMeta('reviewSeen', '${DateTime.now().year}');
    await _afterRewardChange();
  }

  Future<int> claimEverything() async {
    final c = await claimAll(db, DateTime.now());
    if (c > 0) {
      await sound('coin');
      await _afterRewardChange();
    }
    return c;
  }

  /// Kaufen; null = gekauft, sonst Fehlermeldung.
  Future<String?> buy(ShopItem item) async {
    final error = await buyItem(db, item, level, DateTime.now());
    if (error == null) {
      await _applyAppIcon(item);
      await sound('coin');
      await _afterRewardChange();
    }
    return error;
  }

  Future<void> equip(ShopItem item) async {
    await equipItem(db, item);
    await _applyAppIcon(item);
    rewards = await loadRewards(db, DateTime.now());
    notifyListeners();
  }

  /// Gekauftes/angelegtes App-Icon auf dem Startbildschirm setzen
  Future<void> _applyAppIcon(ShopItem item) async {
    if (item.kind == ShopKind.appIcon) await system.setLauncherIcon(item.id.split(':').last);
  }

  /// Abholen kann ein neues Level bringen (XP für abgeholte Stufen).
  /// Die Kennzahlen ändern sich dabei nicht, nur der Abhol-Stand.
  Future<void> _afterRewardChange() async {
    final now = DateTime.now();
    final repo = AchievementRepository(db);
    final current = achievements;
    final ach = current == null
        ? await repo.load(now: now)
        : await repo.withClaims(current, now: now);
    await creditCookies(db, collector, now, achievements: ach);
    await updateHomeWidget(db, collector, now, achievements: ach);
    await _load(computed: ach);
  }

  /// Tageslimit setzen (null = entfernen). [totalLimitKey] = alle Apps.
  Future<void> setLimit(String package, int? minutes) async {
    await db.setLimit(package, minutes);
    // Nach einer Änderung darf am selben Tag erneut benachrichtigt werden
    await db.setMeta('limitNotified:$package', '');
    if (minutes != null && !notificationsEnabled) await system.requestNotificationPermission();
    await _load();
    await _refreshBlock(sync: true);
  }

  // ---------- Limit-Sperre ----------

  /// Braucht diese Änderung die Sperr-PIN? Ja, wenn die Sperre an ist und
  /// ein App-Limit gelockert oder entfernt wird (sonst wäre die Sperre mit
  /// zwei Tipps umgangen). Strenger machen geht ohne PIN.
  bool limitChangeNeedsPin(String package, int? minutes) {
    if (!block.enabled || package == totalLimitKey) return false;
    final old = limits[package];
    if (old == null) return false;
    return minutes == null || minutes > old;
  }

  Future<void> _refreshBlock({bool sync = false}) async {
    try {
      var s = await collector.blockStatus();
      if (sync && s.enabled) {
        await collector.setBlockConfig(enabled: true, limits: appLimits);
        s = await collector.blockStatus();
      }
      block = s;
      notifyListeners();
    } catch (_) {
      // Plattform ohne Sperre (Tests ohne Plugin)
    }
  }

  Future<void> setBlockEnabled(bool on) async {
    await collector.setBlockConfig(enabled: on, limits: appLimits);
    await _refreshBlock();
  }

  Future<void> setBlockPin(String pin) async {
    await collector.setBlockPin(pin);
    await _refreshBlock();
  }

  Future<({bool ok, int wait})> verifyBlockPin(String pin) => collector.verifyBlockPin(pin);

  Future<void> requestNotifications() => system.requestNotificationPermission();
}
