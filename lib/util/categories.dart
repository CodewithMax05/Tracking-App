import 'package:material_ui/material_ui.dart';

/// App-Kategorien, wie Android sie liefert (ApplicationInfo.category).
/// Viele Apps setzen keine Kategorie, die landen bei "Sonstige".
const categoryNames = {
  0: 'Spiele',
  1: 'Musik & Audio',
  2: 'Video',
  3: 'Fotos',
  4: 'Soziale Medien',
  5: 'Nachrichten',
  6: 'Navigation',
  7: 'Produktivität',
  8: 'Bedienungshilfen',
};

String categoryName(int category) => categoryNames[category] ?? 'Sonstige';

IconData categoryIcon(int category) => switch (category) {
  0 => Icons.sports_esports_rounded,
  1 => Icons.headphones_rounded,
  2 => Icons.movie_rounded,
  3 => Icons.photo_rounded,
  4 => Icons.forum_rounded,
  5 => Icons.newspaper_rounded,
  6 => Icons.map_rounded,
  7 => Icons.work_rounded,
  8 => Icons.accessibility_new_rounded,
  _ => Icons.apps_rounded,
};
