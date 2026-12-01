import 'package:material_ui/material_ui.dart';

import '../usage/session_builder.dart';
import '../usage/usage_channel.dart';
import '../usage/usage_models.dart';
import '../util/format.dart';

/// M0-Testoberfläche: zeigt die Rohdaten eines Tages und unsere Auswertung.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _channel = UsageChannel();

  bool? _hasPermission;
  bool _loading = false;
  String? _error;

  DateTime _day = _dateOnly(DateTime.now());
  List<UsageEvent> _events = [];
  Map<String, AggregatedUsage> _system = {};
  Map<String, AppInfo> _apps = {};
  UsageReport? _report;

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

  // Wenn der Nutzer aus den Einstellungen zurückkommt, neu prüfen
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkAndLoad();
  }

  Future<void> _checkAndLoad() async {
    final ok = await _channel.hasPermission();
    if (!mounted) return;
    setState(() => _hasPermission = ok);
    if (ok) await _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final start = _day;
      final dayEnd = start.add(const Duration(days: 1));
      final now = DateTime.now();
      final end = now.isBefore(dayEnd) ? now : dayEnd;

      final events = await _channel.queryEvents(start, end);
      final system = await _channel.queryAggregated(start, end);
      final report = buildReport(events, start, end);

      final packages = {
        ...events.map((e) => e.package),
        ...system.map((s) => s.package),
      };
      final apps = await _channel.appInfo(packages);

      if (!mounted) return;
      setState(() {
        _events = events;
        _system = {for (final s in system) s.package: s};
        _apps = apps;
        _report = report;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeDay(int delta) {
    final next = _day.add(Duration(days: delta));
    if (next.isAfter(_dateOnly(DateTime.now()))) return;
    setState(() => _day = next);
    _load();
  }

  String _label(String pkg) => _apps[pkg]?.label ?? pkg;

  @override
  Widget build(BuildContext context) {
    if (_hasPermission == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_hasPermission == false) return _PermissionView(onGrant: _channel.openPermissionSettings);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tracking-App · M0'),
          actions: [
            IconButton(
              tooltip: 'Neu laden',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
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
                      onPressed: () => _changeDay(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    SizedBox(
                      width: 120,
                      child: Text(formatDay(_day),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    IconButton(
                      onPressed: _day == _dateOnly(DateTime.now()) ? null : () => _changeDay(1),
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
      _overview(report),
      _sessions(report),
      _eventList(),
    ]);
  }

  Widget _overview(UsageReport report) {
    final apps = report.apps.values.toList()
      ..sort((a, b) => (b.active + b.foregroundService)
          .compareTo(a.active + a.foregroundService));

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatCard('Bildschirm an', formatDuration(report.screenOn)),
              _StatCard('Aktive App-Zeit', formatDuration(report.totalActive)),
              _StatCard('Entsperrungen', '${report.unlocks}'),
              _StatCard('Roh-Events', '${_events.length}'),
            ],
          ),
        ),
        if (apps.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Noch keine Nutzung an diesem Tag.'),
          ),
        for (final a in apps) _appTile(a),
      ],
    );
  }

  Widget _appTile(AppUsageSummary a) {
    final sys = _system[a.package];
    final info = _apps[a.package];
    final lines = <String>[
      'Aktiv: ${formatDuration(a.active)} · ${a.launches}× geöffnet',
      if (sys != null) 'System sagt: ${formatDuration(sys.foreground)} Vordergrund',
      if (a.foregroundService > Duration.zero || (sys?.foregroundService ?? Duration.zero) > Duration.zero)
        'Hintergrund-Dienst: ${formatDuration(a.foregroundService)}'
            '${sys?.foregroundService != null ? ' (System: ${formatDuration(sys!.foregroundService!)})' : ''}',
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

class _PermissionView extends StatelessWidget {
  final VoidCallback onGrant;

  const _PermissionView({required this.onGrant});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tracking-App')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lock_open, size: 48),
            const SizedBox(height: 16),
            Text('Nutzungszugriff erforderlich',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            const Text(
              'Damit die App sehen kann, welche Apps du wie lange nutzt, '
              'musst du ihr in den Einstellungen den „Nutzungszugriff“ erlauben. '
              'Die Daten bleiben auf deinem Gerät.',
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onGrant,
              icon: const Icon(Icons.settings),
              label: const Text('Einstellungen öffnen'),
            ),
          ],
        ),
      ),
    );
  }
}
