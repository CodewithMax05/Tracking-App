import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';

/// Dialoge rund um die Limit-Sperre: Sperr-PIN festlegen und prüfen,
/// Sperre einrichten.

/// Neue Sperr-PIN festlegen. Selbst eingetippt: zweimal eingeben.
/// "Zufällige PIN": wird erzeugt und bleibt verborgen (man kennt sie dann
/// selbst nicht, außer man schaut mit dem Auge nach). null = abgebrochen.
Future<String?> askNewBlockPin(BuildContext context) async {
  final first = await _pinDialog(
    context,
    title: 'Sperr-PIN festlegen',
    text:
        'Mit dieser PIN (4 bis 8 Ziffern) entsperrst du gesperrte Apps. '
        'Tipp: Lass dir eine zufällige PIN erzeugen und gib sie jemand anderem, '
        'dann hältst du dich leichter dran.',
    allowGenerate: true,
  );
  if (first == null || !context.mounted) return null;
  if (first.generated) return first.pin;
  final second = await _pinDialog(
    context,
    title: 'PIN wiederholen',
    text: 'Zur Sicherheit noch einmal.',
  );
  if (second == null || !context.mounted) return null;
  if (first.pin != second.pin) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Die PINs stimmen nicht überein.')));
    return null;
  }
  return first.pin;
}

/// Sperr-PIN abfragen und prüfen. true = richtig.
Future<bool> confirmBlockPin(BuildContext context, AppState state, {required String reason}) async {
  String? error;
  for (;;) {
    if (!context.mounted) return false;
    final entered = await _pinDialog(
      context,
      title: 'Sperr-PIN eingeben',
      text: reason,
      error: error,
    );
    if (entered == null) return false;
    final r = await state.verifyBlockPin(entered.pin);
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

Future<({String pin, bool generated})?> _pinDialog(
  BuildContext context, {
  required String title,
  required String text,
  String? error,
  bool allowGenerate = false,
}) => showDialog<({String pin, bool generated})>(
  context: context,
  builder: (_) => _PinDialog(title: title, text: text, error: error, allowGenerate: allowGenerate),
);

/// Zufällige 6-stellige PIN (sicherer Zufall).
String randomPin() {
  final r = Random.secure();
  return List.generate(6, (_) => r.nextInt(10)).join();
}

/// PIN-Eingabe mit Augen-Symbol (anzeigen/verbergen) und auf Wunsch
/// "Zufällige PIN erzeugen". Eigenes Widget, damit das Eingabefeld erst nach
/// der Ausblend-Animation aufgeräumt wird.
class _PinDialog extends StatefulWidget {
  final String title;
  final String text;
  final String? error;
  final bool allowGenerate;

  const _PinDialog({
    required this.title,
    required this.text,
    this.error,
    this.allowGenerate = false,
  });

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _controller = TextEditingController();
  bool _visible = false;
  bool _generated = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _controller.text;
    if (pin.length >= 4) Navigator.of(context).pop((pin: pin, generated: _generated));
  }

  void _generate() => setState(() {
    _controller.text = randomPin();
    _generated = true;
    _visible = false; // bleibt verborgen, bis man aufs Auge tippt
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.text),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: !widget.allowGenerate,
              obscureText: !_visible,
              keyboardType: TextInputType.number,
              maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'PIN',
                errorText: widget.error,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _visible ? 'PIN verbergen' : 'PIN anzeigen',
                  onPressed: () => setState(() => _visible = !_visible),
                  icon: Icon(_visible ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                ),
              ),
              // Selbst geändert: dann ist es keine erzeugte PIN mehr
              onChanged: (_) {
                if (_generated) setState(() => _generated = false);
              },
              onSubmitted: (_) => _submit(),
            ),
            if (widget.allowGenerate) ...[
              TextButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.casino_rounded),
                label: const Text('Zufällige PIN erzeugen'),
              ),
              if (_generated)
                Text(
                  'Eine zufällige PIN ist eingesetzt und bleibt verborgen. Mit dem Auge kannst du '
                  'sie anzeigen, z. B. um sie jemandem zu geben.',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Abbrechen')),
        FilledButton(onPressed: _submit, child: const Text('OK')),
      ],
    );
  }
}
