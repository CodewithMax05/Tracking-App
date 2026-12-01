import 'package:material_ui/material_ui.dart';
import 'package:usage_collector/usage_collector.dart';

import 'data/database.dart';
import 'data/harvester.dart';
import 'data/stats_repository.dart';
import 'ui/app_icon.dart';
import 'usage/period.dart';
import 'usage/period_stats.dart';

/// Zentraler Zustand der App: Berechtigung, Datensammlung und der gewählte
/// Zeitraum. Die Bildschirme hören per [ListenableBuilder] darauf.
class AppState extends ChangeNotifier {
  final AppDatabase db;
  final UsageCollector collector;
  late final Harvester _harvester = Harvester(db, collector);
  late final StatsRepository stats = StatsRepository(db);
  late final IconCache icons = IconCache(collector);

  AppState(this.db, {this.collector = const UsageCollector()});

  bool? hasPermission;
  bool loading = false;
  String? error;

  /// Wird nach jeder Sammlung erhöht, damit Detailseiten neu laden.
  int revision = 0;

  PeriodKind kind = PeriodKind.day;
  Period period = Period.containing(PeriodKind.day, DateTime.now());
  PeriodData? data;
  Map<String, AppInfo> apps = {};
  DateTime? oldest;

  /// Zeigt der Zeitraum "heute"? Dann springt er nach Mitternacht mit.
  bool _followsNow = true;

  String label(String pkg) => apps[pkg]?.label ?? pkg;
  bool isLauncher(String pkg) => apps[pkg]?.isLauncher ?? false;
  int category(String pkg) => apps[pkg]?.category ?? -1;

  /// Beim Start und bei jeder Rückkehr in die App.
  Future<void> resume() async {
    final ok = await collector.hasPermission();
    hasPermission = ok;
    notifyListeners();
    if (!ok) return;
    if (_followsNow) period = Period.containing(kind, DateTime.now());
    await refresh();
  }

  /// Neue Events holen, Tageswerte berechnen, Zeitraum neu laden.
  Future<HarvestResult?> refresh() async {
    if (loading) return null;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _harvester.run(source: 'App');
      revision++;
      await _load();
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

  Future<void> _load() async {
    // Schnelles Weiterblättern: nur das Ergebnis des letzten Aufrufs zählt
    final id = ++_loadId;
    final p = period;
    final newApps = await db.appInfos();
    final newOldest = await db.oldestEvent();
    final newData = await stats.load(p);
    if (id != _loadId) return;
    apps = newApps;
    oldest = newOldest;
    data = newData;
    icons.ensure(newData.apps.map((a) => a.package));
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

  /// Wechselt in die Tagesansicht für [day].
  Future<void> openDay(DateTime day) async {
    kind = PeriodKind.day;
    await _show(Period.containing(PeriodKind.day, day));
  }

  Future<void> _show(Period p) async {
    period = p;
    _followsNow = p.contains(DateTime.now());
    notifyListeners();
    await _load();
  }
}
