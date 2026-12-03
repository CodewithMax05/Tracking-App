import 'package:material_ui/material_ui.dart';

/// Goldene Cookie-Farbe (Kontostand, Abholen-Knöpfe)
const cookieGold = Color(0xFFF2C14E);

/// Cookie-Kontostand als goldene Pille; zählt bei Änderungen hoch.
class CookieChip extends StatelessWidget {
  final int balance;
  final bool large;

  /// Kleiner Pfeil: Antippen öffnet ein Menü
  final bool menu;

  const CookieChip({super.key, required this.balance, this.large = false, this.menu = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (large ? theme.textTheme.titleLarge! : theme.textTheme.titleMedium!).copyWith(
      color: Colors.black87,
      fontWeight: FontWeight.w900,
    );
    return Semantics(
      label: '$balance Cookies',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: large ? 18 : 14, vertical: large ? 10 : 7),
        decoration: BoxDecoration(
          color: cookieGold,
          borderRadius: BorderRadius.circular(100),
          boxShadow: [
            BoxShadow(
              color: cookieGold.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: balance.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🍪 ${v.round()}', style: style),
              if (menu) const Icon(Icons.expand_more_rounded, size: 20, color: Colors.black87),
            ],
          ),
        ),
      ),
    );
  }
}

/// Knopf "Abholen +X 🍪"
class ClaimButton extends StatelessWidget {
  final int cookies;
  final String label;
  final VoidCallback? onPressed;

  const ClaimButton({
    super.key,
    required this.cookies,
    required this.onPressed,
    this.label = 'Abholen',
  });

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: cookieGold,
      foregroundColor: Colors.black87,
      textStyle: const TextStyle(fontWeight: FontWeight.w800),
    ),
    onPressed: onPressed,
    child: Text(label.isEmpty ? '+$cookies 🍪' : '$label  +$cookies 🍪'),
  );
}
