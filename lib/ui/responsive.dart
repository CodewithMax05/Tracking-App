import 'package:material_ui/material_ui.dart';

/// Ab dieser Breite (dp) gilt der Bildschirm als "breit": Quermodus,
/// Tablets, aufgeklappte Foldables. Navigation wandert dann an die Seite.
const wideBreakpoint = 600.0;

/// Ab dieser Inhaltsbreite stehen Karten in zwei Spalten.
const twoColumnBreakpoint = 640.0;

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideBreakpoint;

/// Platz unter dem Inhalt, damit die schwebende Navigationsleiste (nur
/// hochkant) nichts verdeckt.
double bottomSpace(BuildContext context) =>
    isWide(context) ? 24 + MediaQuery.paddingOf(context).bottom : 120;

/// Zwei Spalten, wenn genug Platz ist, sonst alles untereinander.
class TwoColumns extends StatelessWidget {
  final List<Widget> left;
  final List<Widget> right;
  final double gap;

  const TwoColumns({super.key, required this.left, required this.right, this.gap = 12});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        List<Widget> spaced(List<Widget> items) => [
          for (final (i, w) in items.indexed) ...[if (i > 0) SizedBox(height: gap), w],
        ];
        if (box.maxWidth < twoColumnBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: spaced([...left, ...right]),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced(left)),
            ),
            SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: spaced(right),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Begrenzt die Breite (z. B. Listen auf Tablets) und zentriert.
class MaxWidth extends StatelessWidget {
  final double width;
  final Widget child;

  const MaxWidth({super.key, this.width = 840, required this.child});

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}
