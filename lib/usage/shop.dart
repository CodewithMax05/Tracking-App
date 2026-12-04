import 'package:material_ui/material_ui.dart' show Color, IconData, Icons;

import '../util/days.dart';

/// Cookies pro volle Stunde App-Zeit.
const cookiesPerHour = 10;

/// Cookies pro Erfolgsstufe (Bronze bis Diamant, dazu Legende).
const tierCookies = [10, 25, 50, 100, 250, 500];

/// Cookies beim Erreichen von [level].
int levelCookies(int level) => 50 * level;

/// Bonus für einen neuen Tagesrekord (einmal pro Tag).
const recordBonus = 30;

/// Ab diesem Level ist der Shop offen.
const shopUnlockLevel = 5;

/// Goldene Stunde des Tages (9 bis 21 Uhr): In dieser Stunde zählt App-Zeit
/// doppelt für Cookies. Zufällig, aber für jeden Tag fest, damit App und
/// Hintergrund-Job dasselbe Ergebnis haben.
int goldenHourOf(DateTime day) {
  var h = (dayKey(day) * 2654435761) & 0xffffffff;
  h ^= h >> 13;
  h = (h * 1274126177) & 0xffffffff;
  return 9 + h % 13;
}

enum ShopKind { theme, appIcon, widget, shape, frame, effect, sounds, title, booster, streakFreeze }

/// Spezialbelohnungen: nicht kaufbar, sondern freigeschaltet.
enum Special {
  /// ab [ShopItem.minLevel]
  level,

  /// ab 30 Tagen Serie (Rekord)
  streak30,

  /// im Dezember gratis abholen (bleibt danach)
  december,

  /// nach dem Jahresrückblick
  yearReview,
}

class ShopItem {
  final String id;
  final ShopKind kind;
  final String name;
  final String description;
  final int price;
  final int minLevel;
  final IconData icon;

  /// Für Farbthemen: Grundfarbe; App-Icons: Verlauf von [seed] zu [seed2]
  final Color? seed;
  final Color? seed2;

  /// Spezialbelohnung (nicht kaufbar), sonst null
  final Special? special;

  const ShopItem({
    required this.id,
    required this.kind,
    required this.name,
    required this.description,
    required this.price,
    required this.icon,
    this.minLevel = shopUnlockLevel,
    this.seed,
    this.seed2,
    this.special,
  });

  /// Gehört jedem von Anfang an (Standard-Ausrüstung)
  bool get free => price == 0 && special == null;
  bool get consumable => kind == ShopKind.booster || kind == ShopKind.streakFreeze;

  /// So bekommt man eine Spezialbelohnung
  String get unlockHint => switch (special) {
    Special.level => 'Belohnung für Level $minLevel',
    Special.streak30 => 'Belohnung für 30 Tage Serie',
    Special.december => 'Nur im Dezember, gratis',
    Special.yearReview => 'Belohnung für den Jahresrückblick',
    null => '',
  };
}

const defaultTheme = 'theme:ocean';
const defaultShape = 'shape:cookie';
const defaultTitle = 'title:rookie';
const defaultAppIcon = 'icon:ocean';
const defaultWidget = 'widget:classic';
const defaultFrame = 'frame:none';
const defaultEffect = 'effect:confetti';
const defaultSounds = 'sounds:classic';

const shopItems = <ShopItem>[
  // Farbthemen
  ShopItem(
    id: defaultTheme,
    kind: ShopKind.theme,
    name: 'Ozean',
    description: 'Das Standard-Blau',
    price: 0,
    minLevel: 1,
    icon: Icons.water_rounded,
    seed: Color(0xFF2F5D8A),
  ),
  ShopItem(
    id: 'theme:sunset',
    kind: ShopKind.theme,
    name: 'Sunset',
    description: 'Warmes Orange',
    price: 400,
    icon: Icons.wb_twilight_rounded,
    seed: Color(0xFFE0703A),
  ),
  ShopItem(
    id: 'theme:forest',
    kind: ShopKind.theme,
    name: 'Wald',
    description: 'Ruhiges Grün',
    price: 400,
    icon: Icons.forest_rounded,
    seed: Color(0xFF2E7D4F),
  ),
  ShopItem(
    id: 'theme:berry',
    kind: ShopKind.theme,
    name: 'Beere',
    description: 'Kräftiges Pink',
    price: 500,
    icon: Icons.local_florist_rounded,
    seed: Color(0xFFB0306A),
  ),
  ShopItem(
    id: 'theme:neon',
    kind: ShopKind.theme,
    name: 'Neon',
    description: 'Leuchtendes Violett',
    price: 600,
    icon: Icons.bolt_rounded,
    seed: Color(0xFF7C3AED),
  ),
  ShopItem(
    id: 'theme:midnight',
    kind: ShopKind.theme,
    name: 'Mitternacht',
    description: 'Tiefschwarz, ideal für OLED-Displays',
    price: 800,
    minLevel: 8,
    icon: Icons.dark_mode_rounded,
    seed: Color(0xFF5B6CFF),
  ),
  ShopItem(
    id: 'theme:rainbow',
    kind: ShopKind.theme,
    name: 'Regenbogen',
    description: 'Alle Farben, die Leiste schillert',
    price: 0,
    icon: Icons.looks_rounded,
    minLevel: 10,
    seed: Color(0xFFE040FB),
    special: Special.level,
  ),
  ShopItem(
    id: 'theme:winter',
    kind: ShopKind.theme,
    name: 'Winterzauber',
    description: 'Winternacht mit Schneefall, nur im Dezember',
    price: 0,
    icon: Icons.ac_unit_rounded,
    minLevel: 1,
    seed: Color(0xFF00BCD4),
    special: Special.december,
  ),
  ShopItem(
    id: 'theme:galaxy',
    kind: ShopKind.theme,
    name: 'Galaxie',
    description: 'Tiefschwarzes All mit funkelnden Sternen',
    price: 0,
    icon: Icons.nights_stay_rounded,
    minLevel: 50,
    seed: Color(0xFF7C4DFF),
    special: Special.level,
  ),
  // App-Icons (Startbildschirm)
  ShopItem(
    id: 'icon:ocean',
    kind: ShopKind.appIcon,
    name: 'Ozean',
    description: 'Das Standard-Icon',
    price: 0,
    minLevel: 1,
    icon: Icons.phone_android_rounded,
    seed: Color(0xFF2F5D8A),
    seed2: Color(0xFF6A4FB0),
  ),
  ShopItem(
    id: 'icon:sunset',
    kind: ShopKind.appIcon,
    name: 'Sunset',
    description: 'Orange bis Pink',
    price: 300,
    minLevel: 5,
    icon: Icons.phone_android_rounded,
    seed: Color(0xFFE0703A),
    seed2: Color(0xFFC2366B),
  ),
  ShopItem(
    id: 'icon:forest',
    kind: ShopKind.appIcon,
    name: 'Wald',
    description: 'Grün bis Petrol',
    price: 300,
    minLevel: 5,
    icon: Icons.phone_android_rounded,
    seed: Color(0xFF2E7D4F),
    seed2: Color(0xFF1F5C6B),
  ),
  ShopItem(
    id: 'icon:berry',
    kind: ShopKind.appIcon,
    name: 'Beere',
    description: 'Pink bis Lila',
    price: 300,
    minLevel: 5,
    icon: Icons.phone_android_rounded,
    seed: Color(0xFFB0306A),
    seed2: Color(0xFF6A2C9E),
  ),
  ShopItem(
    id: 'icon:neon',
    kind: ShopKind.appIcon,
    name: 'Neon',
    description: 'Violett bis Magenta',
    price: 400,
    minLevel: 5,
    icon: Icons.phone_android_rounded,
    seed: Color(0xFF7C3AED),
    seed2: Color(0xFFDB2777),
  ),
  ShopItem(
    id: 'icon:midnight',
    kind: ShopKind.appIcon,
    name: 'Mitternacht',
    description: 'Fast schwarz',
    price: 500,
    minLevel: 8,
    icon: Icons.phone_android_rounded,
    seed: Color(0xFF000000),
    seed2: Color(0xFF1A1F3A),
  ),
  ShopItem(
    id: 'icon:gold',
    kind: ShopKind.appIcon,
    name: 'Gold',
    description: 'Für echte Profis',
    price: 1000,
    minLevel: 10,
    icon: Icons.phone_android_rounded,
    seed: Color(0xFFF2C14E),
    seed2: Color(0xFFE07A1F),
  ),
  ShopItem(
    id: 'icon:rainbow',
    kind: ShopKind.appIcon,
    name: 'Regenbogen',
    description: 'Das seltenste Icon',
    price: 0,
    icon: Icons.looks_rounded,
    minLevel: 20,
    seed: Color(0xFFFF5252),
    seed2: Color(0xFF7C4DFF),
    special: Special.level,
  ),
  // Homescreen-Widget
  ShopItem(
    id: 'widget:classic',
    kind: ShopKind.widget,
    name: 'Klassisch',
    description: 'Blau, wie die App',
    price: 0,
    icon: Icons.widgets_rounded,
    minLevel: 1,
    seed: Color(0xFF2F5D8A),
    seed2: Color(0xFF6A4FB0),
  ),
  ShopItem(
    id: 'widget:light',
    kind: ShopKind.widget,
    name: 'Hell',
    description: 'Weiß mit dunkler Schrift',
    price: 200,
    icon: Icons.light_mode_rounded,
    seed: Color(0xFFFFFFFF),
    seed2: Color(0xFFE8ECF4),
  ),
  ShopItem(
    id: 'widget:dark',
    kind: ShopKind.widget,
    name: 'Dunkel',
    description: 'Schwarz, passt zu jedem Hintergrund',
    price: 200,
    icon: Icons.dark_mode_rounded,
    seed: Color(0xFF101018),
    seed2: Color(0xFF23232E),
  ),
  ShopItem(
    id: 'widget:sunset',
    kind: ShopKind.widget,
    name: 'Sunset',
    description: 'Orange bis Pink',
    price: 300,
    icon: Icons.wb_twilight_rounded,
    seed: Color(0xFFE0703A),
    seed2: Color(0xFFC2366B),
  ),
  ShopItem(
    id: 'widget:rainbow',
    kind: ShopKind.widget,
    name: 'Regenbogen',
    description: 'Bunt wie nichts anderes',
    price: 600,
    icon: Icons.looks_rounded,
    minLevel: 10,
    seed: Color(0xFFFF5252),
    seed2: Color(0xFF7C4DFF),
  ),
  // Abzeichen-Formen
  ShopItem(
    id: defaultShape,
    kind: ShopKind.shape,
    name: 'Keks',
    description: 'Die klassische Form',
    price: 0,
    minLevel: 1,
    icon: Icons.cookie_rounded,
  ),
  ShopItem(
    id: 'shape:flower',
    kind: ShopKind.shape,
    name: 'Blume',
    description: 'Sechs runde Blütenblätter',
    price: 250,
    icon: Icons.local_florist_rounded,
  ),
  ShopItem(
    id: 'shape:sun',
    kind: ShopKind.shape,
    name: 'Sonne',
    description: 'Runde Scheibe mit Strahlen',
    price: 250,
    icon: Icons.wb_sunny_rounded,
  ),
  ShopItem(
    id: 'shape:star',
    kind: ShopKind.shape,
    name: 'Stern',
    description: 'Fünf Spitzen',
    price: 400,
    minLevel: 7,
    icon: Icons.star_rounded,
  ),
  // Titel
  ShopItem(
    id: defaultTitle,
    kind: ShopKind.title,
    name: 'Neuling',
    description: 'Jeder fängt mal an',
    price: 0,
    minLevel: 1,
    icon: Icons.emoji_people_rounded,
  ),
  ShopItem(
    id: 'title:thumb',
    kind: ShopKind.title,
    name: 'Daumen-Athlet',
    description: 'Für schnelle Wischer',
    price: 150,
    icon: Icons.swipe_rounded,
  ),
  ShopItem(
    id: 'title:owl',
    kind: ShopKind.title,
    name: 'Nachteule',
    description: 'Wach, wenn andere schlafen',
    price: 200,
    icon: Icons.nightlight_round,
  ),
  ShopItem(
    id: 'title:scroll',
    kind: ShopKind.title,
    name: 'Scroll-Legende',
    description: 'Unendlich weit gescrollt',
    price: 300,
    icon: Icons.unfold_more_rounded,
  ),
  ShopItem(
    id: 'title:royal',
    kind: ShopKind.title,
    name: 'Bildschirm-Royalty',
    description: 'Ab Level 10',
    price: 500,
    minLevel: 10,
    icon: Icons.workspace_premium_rounded,
  ),
  ShopItem(
    id: 'title:pixelgod',
    kind: ShopKind.title,
    name: 'Pixel-Gott',
    description: 'Ab Level 20',
    price: 1000,
    minLevel: 20,
    icon: Icons.auto_awesome_rounded,
  ),
  ShopItem(
    id: 'title:prestige',
    kind: ShopKind.title,
    name: 'Prestige',
    description: 'Belohnung für Level 25',
    price: 0,
    icon: Icons.military_tech_rounded,
    minLevel: 25,
    special: Special.level,
  ),
  ShopItem(
    id: 'title:immortal',
    kind: ShopKind.title,
    name: 'Unsterblich',
    description: 'Belohnung für Level 30',
    price: 0,
    icon: Icons.all_inclusive_rounded,
    minLevel: 30,
    special: Special.level,
  ),
  ShopItem(
    id: 'title:veteran',
    kind: ShopKind.title,
    name: 'Veteran',
    description: 'Belohnung für Level 40',
    price: 0,
    icon: Icons.shield_rounded,
    minLevel: 40,
    special: Special.level,
  ),
  ShopItem(
    id: 'title:icon',
    kind: ShopKind.title,
    name: 'Ikone',
    description: 'Belohnung für Level 75',
    price: 0,
    icon: Icons.star_rounded,
    minLevel: 75,
    special: Special.level,
  ),
  ShopItem(
    id: 'title:max',
    kind: ShopKind.title,
    name: 'MAX',
    description: 'Belohnung für Level 100. Höher geht es nicht.',
    price: 0,
    icon: Icons.emoji_events_rounded,
    minLevel: 100,
    special: Special.level,
  ),
  ShopItem(
    id: 'title:timetraveler',
    kind: ShopKind.title,
    name: 'Zeitreisender',
    description: 'Jahresrückblick angesehen',
    price: 0,
    icon: Icons.history_rounded,
    minLevel: 1,
    special: Special.yearReview,
  ),
  // Effekt bei der Level-Feier
  ShopItem(
    id: 'effect:confetti',
    kind: ShopKind.effect,
    name: 'Konfetti',
    description: 'Bunte Schnipsel',
    price: 0,
    icon: Icons.celebration_rounded,
    minLevel: 1,
  ),
  ShopItem(
    id: 'effect:cookies',
    kind: ShopKind.effect,
    name: 'Keks-Regen',
    description: 'Es regnet Cookies',
    price: 300,
    icon: Icons.cookie_rounded,
  ),
  ShopItem(
    id: 'effect:stars',
    kind: ShopKind.effect,
    name: 'Sternschnuppen',
    description: 'Funkelnde Sterne fallen',
    price: 300,
    icon: Icons.star_rounded,
  ),
  ShopItem(
    id: 'effect:fireworks',
    kind: ShopKind.effect,
    name: 'Feuerwerk',
    description: 'Raketen und Funken',
    price: 500,
    icon: Icons.local_fire_department_rounded,
    minLevel: 8,
  ),
  ShopItem(
    id: 'effect:gold',
    kind: ShopKind.effect,
    name: 'Gold-Konfetti',
    description: 'Nur Gold, nur für Profis',
    price: 0,
    icon: Icons.workspace_premium_rounded,
    minLevel: 30,
    special: Special.level,
  ),
  ShopItem(
    id: 'effect:diamonds',
    kind: ShopKind.effect,
    name: 'Diamantregen',
    description: 'Funkelnde Diamanten, Belohnung für Level 75',
    price: 0,
    icon: Icons.diamond_rounded,
    minLevel: 75,
    special: Special.level,
  ),
  // Töne
  ShopItem(
    id: 'sounds:classic',
    kind: ShopKind.sounds,
    name: 'Klassisch',
    description: 'Die Standard-Töne',
    price: 0,
    icon: Icons.music_note_rounded,
    minLevel: 1,
  ),
  ShopItem(
    id: 'sounds:retro',
    kind: ShopKind.sounds,
    name: 'Retro 8-Bit',
    description: 'Wie auf der alten Spielkonsole',
    price: 250,
    icon: Icons.videogame_asset_rounded,
  ),
  // Rahmen um das Level-Abzeichen
  ShopItem(
    id: 'frame:none',
    kind: ShopKind.frame,
    name: 'Ohne',
    description: 'Kein Rahmen',
    price: 0,
    icon: Icons.crop_free_rounded,
    minLevel: 1,
  ),
  ShopItem(
    id: 'frame:silver',
    kind: ShopKind.frame,
    name: 'Silber',
    description: 'Schlichter Silberring',
    price: 250,
    icon: Icons.radio_button_unchecked_rounded,
    seed: Color(0xFFB8C2CC),
  ),
  ShopItem(
    id: 'frame:gold',
    kind: ShopKind.frame,
    name: 'Gold',
    description: 'Glänzender Goldring',
    price: 400,
    icon: Icons.brightness_7_rounded,
    minLevel: 6,
    seed: Color(0xFFF2C14E),
  ),
  ShopItem(
    id: 'frame:holo',
    kind: ShopKind.frame,
    name: 'Holo',
    description: 'Schimmert in allen Farben',
    price: 0,
    icon: Icons.auto_awesome_rounded,
    minLevel: 15,
    seed: Color(0xFF8FB4FF),
    special: Special.level,
  ),
  ShopItem(
    id: 'frame:flames',
    kind: ShopKind.frame,
    name: 'Flammen',
    description: 'Für echte Dranbleiber',
    price: 0,
    icon: Icons.local_fire_department_rounded,
    minLevel: 1,
    seed: Color(0xFFFF8A3D),
    special: Special.streak30,
  ),
  ShopItem(
    id: 'frame:diamond',
    kind: ShopKind.frame,
    name: 'Diamant',
    description: 'Funkelt eisblau, Belohnung für Level 60',
    price: 0,
    icon: Icons.diamond_rounded,
    minLevel: 60,
    seed: Color(0xFFB3E5FC),
    special: Special.level,
  ),
  ShopItem(
    id: 'frame:max',
    kind: ShopKind.frame,
    name: 'Unendlich',
    description: 'Gold und Regenbogen, nur für Level 100',
    price: 0,
    icon: Icons.all_inclusive_rounded,
    minLevel: 100,
    seed: Color(0xFFFFD740),
    special: Special.level,
  ),
  // Verbrauchbar
  ShopItem(
    id: 'booster:xp2',
    kind: ShopKind.booster,
    name: 'XP-Booster',
    description: '24 Stunden doppelte Erfahrungspunkte für App-Zeit',
    price: 250,
    icon: Icons.rocket_launch_rounded,
  ),
  ShopItem(
    id: 'booster:cookies2',
    kind: ShopKind.booster,
    name: 'Cookie-Booster',
    description: '24 Stunden doppelte Cookies für App-Zeit',
    price: 300,
    icon: Icons.cookie_rounded,
  ),
  ShopItem(
    id: 'booster:golden',
    kind: ShopKind.booster,
    name: 'Extra goldene Stunde',
    description: 'Ab jetzt 60 Minuten doppelte Cookies (1× pro Tag)',
    price: 200,
    icon: Icons.wb_sunny_rounded,
  ),
  ShopItem(
    id: 'booster:streak',
    kind: ShopKind.streakFreeze,
    name: 'Serien-Schutz',
    description: 'Heute zählt für „Dranbleiber“, auch unter 1 h',
    price: 150,
    icon: Icons.ac_unit_rounded,
  ),
];

ShopItem? shopItem(String id) => shopItems.where((i) => i.id == id).firstOrNull;

/// Wie lange ein XP-Booster wirkt.
const boosterDuration = Duration(hours: 24);
