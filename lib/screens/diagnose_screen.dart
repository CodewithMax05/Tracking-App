import 'package:material_ui/material_ui.dart';
import 'package:usage_collector/usage_collector.dart';

import '../background/background_tasks.dart';
import '../data/database.dart';
import '../data/harvester.dart';
import '../usage/session_builder.dart';
import '../util/days.dart';
import '../util/format.dart';

/// Diagnose (aus der Testoberfläche von M0–M2): vorberechnete Werte, Sitzungen
/// und Roh-Events eines Tages, dazu die Vergleichswerte von Android.
class DiagnoseScreen extends StatefulWidget {
  final AppDatabase db;

  const DiagnoseScreen({super.key, required this.db});

  @override
  State<DiagnoseScreen> createState() => _DiagnoseScreenState();
}

class _DiagnoseScreenState extends State<DiagnoseScreen> with WidgetsBindingObserver {
  final _collector = const UsageCollector();
  late final _harvester = Harvester(widget.db, _collector);

  bool? _hasPermission;
  bool _loading = false;
  bool _loadedOnce = false;
  String? _error;

  DateTime _day = dayStart(DateTime.now());

  // Vorberechnete Werte des Tages
  DailyStat? _dayStat;
  List<DailyAppStat> _appStats = [];
  List<StoredSession> _sessions = [];

  // Roh-Events (Tab "Events") und Systemwerte zum Vergleich
  List<UsageEvent> _events = [];
  Map<String, AggregatedUsage> _system = {};
  Map<String, AppInfo> _apps = {};

  // Infos zur Datenbank
  int _storedEvents = 0;
  DateTime? _oldest;
  HarvestInfo? _lastHarvest;
  DateTime? _lastBackground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAndLoad();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Beim Zurückkehren in die App (z. B. aus den Einstellungen) neu prüfen
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkAndLoad();
  }

  Future<void> _checkAndLoad() async {
    final ok = await _collector.hasPermission();
    if (!mounted) return;
    setState(() => _hasPermission = ok);
    if (ok) await _harvestAndLoad();
  }

  /// Neue Events von Android holen (berechnet auch die Tageswerte neu),
  /// dann den gewählten Tag anzeigen.
  Future<void> _harvestAndLoad() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final firstRun = await widget.db.lastHarvest() == null;
      final result = await _harvester.run(source: 'App');
      if (firstRun && result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${result.inserted} Events aus den letzten Tagen übernommen.')),
        );
      }
      await _loadDay();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Daten des gewählten Tages aus der Datenbank laden.
  Future<void> _loadDay() async {
    final db = widget.db;
    final start = _day;
    final dayEnd = nextDay(start);
    final now = DateTime.now();
    final end = now.isBefore(dayEnd) ? now : dayEnd;
    final key = dayKey(start);

    final dayStat = await db.dailyStat(key);
    final appStats = await db.dailyAppStatsOf(key);
    final sessions = await db.sessionsOf(key);
    final events = await db.eventsBetween(start, end);
    // Vergleichswerte des Systems (für ältere Tage oft nicht mehr vorhanden)
    final system = await _collector.queryAggregated(start, end);

    final apps = await db.appInfos();
    final storedEvents = await db.eventCount();
    final oldest = await db.oldestEvent();
    final lastHarvest = await db.lastHarvest();
    final lastBackground = await db.lastHarvestBy('Hintergrund');

    if (!mounted) return;
    setState(() {
      _dayStat = dayStat;
      _appStats = appStats;
      _sessions = sessions;
      _events = events;
      _system = {for (final s in system) s.package: s};
      _apps = apps;
      _storedEvents = storedEvents;
      _oldest = oldest;
      _lastHarvest = lastHarvest;
      _lastBackground = lastBackground;
      _loadedOnce = true;
    });
  }

  Future<void> _changeDay(int delta) async {
    final next = addDays(_day, delta);
    if (next.isAfter(dayStart(DateTime.now())) || (delta < 0 && !_canGoBack)) return;
    setState(() {
      _day = next;
      _loading = true;
    });
    try {
      await _loadDay();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _testBackgroundHarvest() async {
    await runBackgroundHarvestOnce();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Hintergrund-Sammlung gestartet. In ein paar Sekunden neu laden.'),
      ),
    );
  }

  String _label(String pkg) => _apps[pkg]?.label ?? pkg;

  bool get _canGoBack => _oldest != null && _day.isAfter(dayStart(_oldest!));

  bool get _canGoForward => _day.isBefore(dayStart(DateTime.now()));

  @override
  Widget build(BuildContext context) {
    if (_hasPermission == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_hasPermission == false) {
      return const Scaffold(body: Center(child: Text('Kein Nutzungszugriff.')));
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Rohdaten'),
          actions: [
            // Zeigt, wie Benachrichtigungen der App aussehen
            IconButton(
              tooltip: 'Beispiel-Benachrichtigung',
              onPressed: () => _collector.showNotification(
                0x54455354,
                '🏆 Gold: Power-Tag',
                '12 h App-Zeit an einem Tag · +100 🍪 zum Abholen',
                channel: 'achievements',
                color: 0xFFF2C14E,
                badge: '🏆',
                tab: 'achievements',
              ),
              icon: const Icon(Icons.notifications_active_outlined),
            ),
            IconButton(
              tooltip: 'Neu laden',
              onPressed: _loading ? null : _harvestAndLoad,
              icon: const Icon(Icons.refresh),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'bg') _testBackgroundHarvest();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'bg', child: Text('Hintergrund-Sammlung testen')),
              ],
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(96),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _canGoBack && !_loading ? () => _changeDay(-1) : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    SizedBox(
                      width: 120,
                      child: Text(
                        formatDay(_day),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: _canGoForward && !_loading ? () => _changeDay(1) : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const TabBar(
                  tabs: [
                    Tab(text: 'Übersicht'),
                    Tab(text: 'Sitzungen'),
                    Tab(text: 'Events'),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    if (_loading && !_loadedOnce) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text('Fehler: $_error')),
      );
    }
    return TabBarView(
      children: [
        RefreshIndicator(onRefresh: _harvestAndLoad, child: _overview()),
        _sessionList(),
        _eventList(),
      ],
    );
  }

  Widget _storageInfo() {
    final theme = Theme.of(context);
    final h = _lastHarvest;
    final lines = [
      '$_storedEvents Events gespeichert'
          '${_oldest != null ? ' seit ${formatDate(_oldest!)}' : ''}',
      if (h != null)
        'Letzte Sammlung: ${formatDay(h.time)} ${formatTime(h.time)} '
            '(${h.source}, +${h.inserted})',
      'Letzte Hintergrund-Sammlung: '
          '${_lastBackground == null ? 'noch keine' : '${formatDay(_lastBackground!)} ${formatTime(_lastBackground!)}'}',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Icon(Icons.storage, size: 18, color: theme.colorScheme.outline),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              lines.join('\n'),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
        ],
      ),
    );
  }

  Widget _overview() {
    final stat = _dayStat;
    final apps = [..._appStats]
      ..sort((a, b) => (b.activeMs + b.serviceMs).compareTo(a.activeMs + a.serviceMs));
    Duration ms(int v) => Duration(milliseconds: v);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _storageInfo(),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatCard('Bildschirm an', formatDuration(ms(stat?.screenOnMs ?? 0))),
              _StatCard(
                'App-Zeit',
                formatDuration(ms(stat?.appTimeMs ?? 0)),
                hint: 'ohne Startbildschirm',
              ),
              _StatCard('Entsperrungen', '${stat?.unlocks ?? 0}'),
              _StatCard('Events (Tag)', '${_events.length}'),
            ],
          ),
        ),
        if (apps.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Keine Nutzung an diesem Tag gespeichert.'),
          ),
        for (final a in apps) _appTile(a),
      ],
    );
  }

  Widget _appTile(DailyAppStat a) {
    final sys = _system[a.packageName];
    final info = _apps[a.packageName];
    final active = Duration(milliseconds: a.activeMs);
    final service = Duration(milliseconds: a.serviceMs);
    final sysService = sys?.foregroundService ?? Duration.zero;
    final lines = <String>[
      'Aktiv: ${formatDuration(active)} · ${a.launches}× geöffnet',
      if (sys != null) 'System sagt: ${formatDuration(sys.foreground)} Vordergrund',
      if (service > Duration.zero || sysService > Duration.zero)
        'Hintergrund-Dienst: ${formatDuration(service)}'
            '${sys != null ? ' (System: ${formatDuration(sysService)})' : ''}',
    ];
    final tag = info?.isLauncher == true
        ? 'Startbildschirm'
        : (info?.isSystem == true ? 'System' : null);
    return ListTile(
      title: Text(_label(a.packageName)),
      subtitle: Text(lines.join('\n')),
      isThreeLine: lines.length > 1,
      trailing: tag == null ? null : Chip(label: Text(tag), visualDensity: VisualDensity.compact),
    );
  }

  Widget _sessionList() {
    final sessions = _sessions.reversed.toList();
    if (sessions.isEmpty) return const Center(child: Text('Keine Sitzungen.'));
    return ListView.separated(
      itemCount: sessions.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final s = sessions[i];
        final start = DateTime.fromMillisecondsSinceEpoch(s.start);
        final end = DateTime.fromMillisecondsSinceEpoch(s.end);
        final isActive = s.type == SessionType.active.index;
        return ListTile(
          dense: true,
          leading: Icon(isActive ? Icons.touch_app : Icons.headphones),
          title: Text(_label(s.packageName)),
          subtitle: Text(
            '${formatTime(start)} – ${formatTime(end)} · '
            '${isActive ? 'aktiv' : 'Hintergrund-Dienst'}',
          ),
          trailing: Text(formatDuration(end.difference(start))),
        );
      },
    );
  }

  Widget _eventList() {
    final events = _events.reversed.toList();
    if (events.isEmpty) return const Center(child: Text('Keine Events.'));
    return ListView.builder(
      itemCount: events.length,
      itemBuilder: (context, i) {
        final e = events[i];
        final cls = e.className;
        return ListTile(
          dense: true,
          leading: Text(
            formatTime(e.time),
            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
          ),
          title: Text('${UsageEventType.name(e.type)} · ${_label(e.package)}'),
          subtitle: Text(cls == null ? e.package : '${e.package}\n${cls.split('.').last}'),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? hint;

  const _StatCard(this.label, this.value, {this.hint});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 170,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(value, style: theme.textTheme.titleLarge),
              if (hint != null)
                Text(
                  hint!,
                  style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
