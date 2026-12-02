import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Grundfarbe der App. Alle anderen Farben leitet Material daraus ab.
const seedColor = Color(0xFF2F5D8A);

/// Theme im Stil von Material 3 Expressive: kräftige Farben, große runde
/// Formen, fette Überschriften und die Expressive-Varianten der Buttons, die
/// Flutter schon mitbringt.
ThemeData buildTheme(
  Brightness brightness, {
  Color seed = seedColor,
  bool amoled = false,
  bool rainbow = false,
}) {
  var scheme = rainbow
      ? rainbowScheme(brightness)
      : ColorScheme.fromSeed(
          seedColor: seed,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
        );
  if (amoled && brightness == Brightness.dark) {
    // Mitternacht: echtes Schwarz spart Akku auf OLED-Displays
    scheme = scheme.copyWith(
      surface: const Color(0xFF000000),
      surfaceContainerLowest: const Color(0xFF000000),
      surfaceContainerLow: const Color(0xFF0A0A0F),
      surfaceContainer: const Color(0xFF101018),
      surfaceContainerHigh: const Color(0xFF16161F),
      surfaceContainerHighest: const Color(0xFF1E1E28),
    );
  }
  final base = ThemeData(colorScheme: scheme, brightness: brightness);
  final t = base.textTheme;

  TextStyle? heavy(TextStyle? s, FontWeight w, [double spacing = 0]) =>
      s?.copyWith(fontWeight: w, letterSpacing: spacing);

  return base.copyWith(
    textTheme: t.copyWith(
      displayLarge: heavy(t.displayLarge, FontWeight.w800, -2),
      displayMedium: heavy(t.displayMedium, FontWeight.w800, -1.5),
      displaySmall: heavy(t.displaySmall, FontWeight.w800, -1),
      headlineLarge: heavy(t.headlineLarge, FontWeight.w800, -0.5),
      headlineMedium: heavy(t.headlineMedium, FontWeight.w700, -0.5),
      headlineSmall: heavy(t.headlineSmall, FontWeight.w700),
      titleLarge: heavy(t.titleLarge, FontWeight.w700),
      titleMedium: heavy(t.titleMedium, FontWeight.w600),
      labelLarge: heavy(t.labelLarge, FontWeight.w600),
    ),
    // Expressive-Varianten (seit material_ui 1.11)
    iconButtonTheme: const IconButtonThemeData(variant: StyleVariant.material3Expressive),
    elevatedButtonTheme: const ElevatedButtonThemeData(variant: StyleVariant.material3Expressive),
    // Statusleisten-Symbole passend zum Hintergrund (auch bei transparenter
    // AppBar, z. B. in den App-Details)
    appBarTheme: AppBarTheme(systemOverlayStyle: overlayStyle(brightness)),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

/// Regenbogen-Thema: neutrale Flächen ohne Farbstich (sonst wirkt alles
/// lila) und je eine eigene Farbe für Primär (Blau), Sekundär (Grün) und
/// Tertiär (Pink). Den Regenbogen selbst zeigen Hintergrund und Leiste.
ColorScheme rainbowScheme(Brightness brightness) {
  ColorScheme from(Color seed, DynamicSchemeVariant variant) => ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: variant,
  );
  final grey = from(const Color(0xFF2962FF), DynamicSchemeVariant.monochrome);
  final blue = from(const Color(0xFF2962FF), DynamicSchemeVariant.vibrant);
  final green = from(const Color(0xFF00C853), DynamicSchemeVariant.tonalSpot);
  final pink = from(const Color(0xFFFF4081), DynamicSchemeVariant.vibrant);
  return grey.copyWith(
    primary: blue.primary,
    onPrimary: blue.onPrimary,
    primaryContainer: blue.primaryContainer,
    onPrimaryContainer: blue.onPrimaryContainer,
    inversePrimary: blue.inversePrimary,
    surfaceTint: blue.primary,
    secondary: green.primary,
    onSecondary: green.onPrimary,
    secondaryContainer: green.primaryContainer,
    onSecondaryContainer: green.onPrimaryContainer,
    tertiary: pink.primary,
    onTertiary: pink.onPrimary,
    tertiaryContainer: pink.primaryContainer,
    onTertiaryContainer: pink.onPrimaryContainer,
  );
}

/// Farben für Diagramme (Kategorien), passend zum Farbschema.
List<Color> chartPalette(ColorScheme c) => [
  c.primary,
  c.tertiary,
  c.secondary,
  Color.lerp(c.primary, const Color(0xFFE8A23A), 0.7)!,
  Color.lerp(c.primary, const Color(0xFF3FA58C), 0.7)!,
  Color.lerp(c.primary, const Color(0xFFD9577B), 0.7)!,
  c.outline,
];

/// Dunkle Statusleisten-Symbole im hellen Theme, helle im dunklen.
SystemUiOverlayStyle overlayStyle(Brightness brightness) =>
    (brightness == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
        .copyWith(statusBarColor: Colors.transparent);
