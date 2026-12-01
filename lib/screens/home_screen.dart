import 'package:material_ui/material_ui.dart';
import 'package:usage_collector/usage_collector.dart';

import '../background/background_tasks.dart';
import '../data/database.dart';
import '../data/harvester.dart';
import '../usage/session_builder.dart';
import '../util/format.dart';
import 'permission_screen.dart';

/// Testoberfläche (M0/M1): zeigt gespeicherte Daten eines Tages und unsere
/// Auswertung.
class HomeScreen extends StatefulWidget {
  final AppDatabase db;

  const HomeScreen({super.key, required this.db});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _collector = const UsageCollector();
  late final _harvester = Harvester(widget.db, _collector);

  bool? _hasPermission;
  bool _loading = false;
  String? _error;

  DateTime _day = _dateOnly(DateTime.now());
  List<UsageEvent> _events = [];
  Map<String, AggregatedUsage> _system = {};
  Map<String, AppInfo> _apps = {};
  UsageReport? _report;

  // Infos zur Datenbank
  int _storedEvents = 0;
  DateTime? _oldest;
  HarvestInfo? _lastHarvest;
  DateTime? _lastBackground;

  static DateTime _dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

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

  /// Neue Events von Android holen, dann den gewählten Tag anzeigen.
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${result.inserted} Events aus den letzten Tagen übernommen.'),
        ));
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
    final dayEnd = start.add(const Duration(days: 1));
    final now = DateTime.now();
    final end = now.isBefore(dayEnd) ? now : dayEnd;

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
      _events = events;
      _report = buildReport(events, start, end);
      _system = {for (final s in system) s.package: s};
      _apps = apps;
      _storedEvents = storedEvents;
      _oldest = oldest;
      _lastHarvest = lastHarvest;
      _lastBackground = lastBackground;
    });
  }

  Future<void> _changeDay(int delta) async {
    final next = _day.add(Duration(days: delta));
    final today = _dateOnly(DateTime.now());
    final first = _oldest == null ? today : _dateOnly(_oldest!);
    if (next.isAfter(today) || next.isBefore(first)) return;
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
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Hintergrund-Sammlung gestartet. In ein paar Sekunden neu laden.'),
    ));
  }

  String _label(String pkg) => _apps[pkg]?.label ?? pkg;

  bool get _canGoBack =>
      _oldest != null && _day.isAfter(_dateOnly(_oldest!));

  bool get _canGoForward => _day.isBefore(_dateOnly(DateTime.now()));

  @override
  Widget build(BuildContext context) {
    if (_hasPermission == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_hasPermission == false) {
      return PermissionScreen(onGrant: _collector.openPermissionSettings);
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tracking-App'),
          actions: [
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
                      child: Text(formatDay(_day),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    IconButton(
                      onPressed: _canGoForward && !_loading ? () => _changeDay(1) : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const TabBar(tabs: [
                  Tab(text: 'Übersicht'),
                  Tab(text: 'Sitzungen'),
                  Tab(text: 'Events'),
                ]),
              ],
            ),
          ),
        ),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    if (_loading && _report == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Fehler: $_error'),
        ),
      );
    }
    final report = _report;
    if (report == null) return const SizedBox.shrink();
    return TabBarView(children: [
      RefreshIndicator(onRefresh: _harvestAndLoad, child: _overview(report)),
      _sessions(report),
      _eventList(),
    ]);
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
            child: Text(lines.join('\n'),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
          ),
        ],
      ),
    );
  }

  Widget _overview(UsageReport report) {
    final apps = report.apps.values.toList()
      ..sort((a, b) => (b.active + b.foregroundService)
          .compareTo(a.active + a.foregroundService));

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
              _StatCard('Bildschirm an', formatDuration(report.screenOn)),
              _StatCard('Aktive App-Zeit', formatDuration(report.totalActive)),
              _StatCard('Entsperrungen', '${report.unlocks}'),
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

  Widget _appTile(AppUsageSummary a) {
    final sys = _system[a.package];
    final info = _apps[a.package];
    final sysService = sys?.foregroundService ?? Duration.zero;
    final lines = <String>[
      'Aktiv: ${formatDuration(a.active)} · ${a.launches}× geöffnet',
      if (sys != null) 'System sagt: ${formatDuration(sys.foreground)} Vordergrund',
      if (a.foregroundService > Duration.zero || sysService > Duration.zero)
        'Hintergrund-Dienst: ${formatDuration(a.foregroundService)}'
            '${sys != null ? ' (System: ${formatDuration(sysService)})' : ''}',
    ];
    return ListTile(
      title: Text(_label(a.package)),
      subtitle: Text(lines.join('\n')),
      isThreeLine: lines.length > 1,
      trailing: info?.isSystem == true
          ? const Chip(label: Text('System'), visualDensity: VisualDensity.compact)
          : null,
    );
  }

  Widget _sessions(UsageReport report) {
    final sessions = report.sessions.reversed.toList();
    if (sessions.isEmpty) return const Center(child: Text('Keine Sitzungen.'));
    return ListView.separated(
      itemCount: sessions.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final s = sessions[i];
        final isActive = s.type == SessionType.active;
        return ListTile(
          dense: true,
          leading: Icon(isActive ? Icons.touch_app : Icons.headphones),
          title: Text(_label(s.package)),
          subtitle: Text('${formatTime(s.start)} – ${formatTime(s.end)} · '
              '${isActive ? 'aktiv' : 'Hintergrund-Dienst'}'),
          trailing: Text(formatDuration(s.duration)),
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
          leading: Text(formatTime(e.time),
              style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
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

  const _StatCard(this.label, this.value);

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
            ],
          ),
        ),
      ),
    );
  }
}
