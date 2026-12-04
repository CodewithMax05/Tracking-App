import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';

/// Dialoge rund um die Limit-Sperre: Sperr-PIN festlegen und prüfen,
/// Sperre einrichten.

/// Neue Sperr-PIN festlegen (zweimal eingeben). null = abgebrochen.
Future<String?> askNewBlockPin(BuildContext context) async {
  final first = await _pinDialog(
    context,
    title: 'Sperr-PIN festlegen',
    text:
        'Mit dieser PIN (4 bis 8 Ziffern) entsperrst du gesperrte Apps. '
        'Tipp: Lass sie dir von jemand anderem setzen, dann hältst du dich leichter dran.',
  );
  if (first == null || !context.mounted) return null;
  final second = await _pinDialog(
    context,
    title: 'PIN wiederholen',
    text: 'Zur Sicherheit noch einmal.',
  );
  if (second == null || !context.mounted) return null;
  if (first != second) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Die PINs stimmen nicht überein.')));
    return null;
  }
  return first;
}

/// Sperr-PIN abfragen und prüfen. true = richtig.
Future<bool> confirmBlockPin(BuildContext context, AppState state, {required String reason}) async {
  String? error;
  for (;;) {
    if (!context.mounted) return false;
    final pin = await _pinDialog(context, title: 'Sperr-PIN eingeben', text: reason, error: error);
    if (pin == null) return false;
    final r = await state.verifyBlockPin(pin);
    if (r.ok) return true;
    error = r.wait > 0 ? 'Zu viele Versuche. Warte ${r.wait} Sekunden.' : 'Falsche PIN';
  }
}

/// Limit-Sperre einschalten: erklären, PIN festlegen, Berechtigung
/// "Über anderen Apps einblenden" holen.
Future<void> setupBlocking(BuildContext context, AppState state) async {
  final go = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
    builder: (context) {
      final theme = Theme.of(context);
      final c = theme.colorScheme;
      Widget point(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: c.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          ],
        ),
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Apps sperren', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              point(
                Icons.block_rounded,
                'Ist das Tageslimit einer App erreicht, legt sich ein Sperrbildschirm darüber.',
              ),
              point(
                Icons.pin_rounded,
                'Entsperren geht nur mit deiner Sperr-PIN und zwei Bestätigungen. '
                'Dann ist die App bis Mitternacht frei.',
              ),
              point(
                Icons.layers_rounded,
                'Dafür braucht GetAddicted die Freigabe „Über anderen Apps einblenden“.',
              ),
              point(
                Icons.notifications_none_rounded,
                'Solange die Sperre an ist, steht eine stille Benachrichtigung „Limit-Sperre aktiv“ da.',
              ),
              point(
                Icons.all_inclusive_rounded,
                'Das Gesamtlimit für alle Apps erinnert weiter nur per Benachrichtigung. '
                'Telefon, Einstellungen und Startbildschirm werden nie gesperrt.',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Einrichten'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (go != true || !context.mounted) return;
  if (!state.block.hasPin) {
    final pin = await askNewBlockPin(context);
    if (pin == null) return;
    await state.setBlockPin(pin);
  }
  await state.setBlockEnabled(true);
  if (!state.block.overlay) {
    await state.system.openGuided(
      'overlay',
      hint: 'Bei GetAddicted „Über anderen Apps einblenden“ erlauben',
    );
  }
}

/// Sperr-PIN ändern (alte PIN nötig).
Future<void> changeBlockPin(BuildContext context, AppState state) async {
  if (!await confirmBlockPin(context, state, reason: 'Aktuelle PIN, um sie zu ändern')) return;
  if (!context.mounted) return;
  final pin = await askNewBlockPin(context);
  if (pin == null) return;
  await state.setBlockPin(pin);
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Neue PIN gespeichert.')));
  }
}

/// PIN vergessen: mit der Displaysperre des Handys bestätigen, dann neu setzen.
Future<void> resetBlockPin(BuildContext context, AppState state) async {
  final ok = await state.lock.authenticate('Sperr-PIN zurücksetzen');
  if (!ok || !context.mounted) return;
  final pin = await askNewBlockPin(context);
  if (pin == null) return;
  await state.setBlockPin(pin);
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Neue PIN gespeichert.')));
  }
}

Future<String?> _pinDialog(
  BuildContext context, {
  required String title,
  required String text,
  String? error,
}) => showDialog<String>(
  context: context,
  builder: (_) => _PinDialog(title: title, text: text, error: error),
);

/// PIN-Eingabe. Eigenes Widget, damit das Eingabefeld erst nach der
/// Ausblend-Animation aufgeräumt wird.
class _PinDialog extends StatefulWidget {
  final String title;
  final String text;
  final String? error;

  const _PinDialog({required this.title, required this.text, this.error});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _controller.text;
    if (pin.length >= 4) Navigator.of(context).pop(pin);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.text),
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 8,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'PIN',
            errorText: widget.error,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _submit(),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Abbrechen')),
      FilledButton(onPressed: _submit, child: const Text('OK')),
    ],
  );
}
