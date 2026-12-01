import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:usage_collector/usage_collector.dart';

/// Lädt App-Icons einmal über den Kotlin-Teil und hält sie im Speicher.
class IconCache extends ChangeNotifier {
  final UsageCollector collector;
  final Map<String, Uint8List?> _icons = {};
  final Set<String> _pending = {};

  IconCache(this.collector);

  Uint8List? operator [](String package) => _icons[package];

  /// Holt fehlende Icons (alle in einem Aufruf).
  Future<void> ensure(Iterable<String> packages) async {
    final missing = packages.where((p) => !_icons.containsKey(p) && !_pending.contains(p)).toSet();
    if (missing.isEmpty) return;
    _pending.addAll(missing);
    try {
      final loaded = await collector.appIcons(missing, size: 144);
      for (final p in missing) {
        _icons[p] = loaded[p];
      }
      notifyListeners();
    } catch (_) {
      // Ohne Icons geht es auch (z. B. in Tests)
    } finally {
      _pending.removeAll(missing);
    }
  }
}

/// App-Icon; solange keins da ist, der erste Buchstabe des Namens.
class AppIcon extends StatelessWidget {
  final IconCache cache;
  final String package;
  final String label;
  final double size;

  const AppIcon({
    super.key,
    required this.cache,
    required this.package,
    required this.label,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cache,
      builder: (context, _) {
        final bytes = cache[package];
        if (bytes != null) {
          return Image.memory(
            bytes,
            width: size,
            height: size,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          );
        }
        final c = Theme.of(context).colorScheme;
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.secondaryContainer,
            borderRadius: BorderRadius.circular(size * 0.32),
          ),
          child: Text(
            label.isEmpty ? '?' : label.characters.first.toUpperCase(),
            style: TextStyle(
              fontSize: size * 0.45,
              fontWeight: FontWeight.w800,
              color: c.onSecondaryContainer,
            ),
          ),
        );
      },
    );
  }
}
