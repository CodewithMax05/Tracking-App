import 'package:material_ui/material_ui.dart';
import 'package:usage_collector/usage_collector.dart';

/// App-Kategorien. 0–8 sind die Kategorien von Android
/// (ApplicationInfo.category), ab 100 eigene Ergänzungen.
abstract final class AppCategory {
  static const unknown = -1;
  static const game = 0;
  static const audio = 1;
  static const video = 2;
  static const image = 3;
  static const social = 4;
  static const news = 5;
  static const maps = 6;
  static const productivity = 7;
  static const accessibility = 8;

  static const communication = 100;
  static const browser = 101;
  static const shopping = 102;
  static const finance = 103;
  static const tools = 104;
  static const system = 105;
  static const launcher = 106;
  static const education = 107;
  static const health = 108;
}

const categoryNames = {
  AppCategory.game: 'Spiele',
  AppCategory.audio: 'Musik & Audio',
  AppCategory.video: 'Video & Streaming',
  AppCategory.image: 'Fotos & Kamera',
  AppCategory.social: 'Soziale Medien',
  AppCategory.news: 'Nachrichten',
  AppCategory.maps: 'Navigation & Reisen',
  AppCategory.productivity: 'Produktivität',
  AppCategory.accessibility: 'Bedienungshilfen',
  AppCategory.communication: 'Kommunikation',
  AppCategory.browser: 'Browser',
  AppCategory.shopping: 'Shopping',
  AppCategory.finance: 'Finanzen',
  AppCategory.tools: 'Werkzeuge',
  AppCategory.system: 'System',
  AppCategory.launcher: 'Startbildschirm',
  AppCategory.education: 'Lernen',
  AppCategory.health: 'Sport & Gesundheit',
};

/// Reihenfolge für die Auswahl in den App-Details.
const selectableCategories = [
  AppCategory.communication,
  AppCategory.social,
  AppCategory.video,
  AppCategory.audio,
  AppCategory.game,
  AppCategory.browser,
  AppCategory.news,
  AppCategory.image,
  AppCategory.maps,
  AppCategory.shopping,
  AppCategory.finance,
  AppCategory.productivity,
  AppCategory.education,
  AppCategory.health,
  AppCategory.tools,
  AppCategory.system,
  AppCategory.unknown,
];

String categoryName(int category) => categoryNames[category] ?? 'Sonstige';

IconData categoryIcon(int category) => switch (category) {
  AppCategory.game => Icons.sports_esports_rounded,
  AppCategory.audio => Icons.headphones_rounded,
  AppCategory.video => Icons.movie_rounded,
  AppCategory.image => Icons.photo_camera_rounded,
  AppCategory.social => Icons.groups_rounded,
  AppCategory.news => Icons.newspaper_rounded,
  AppCategory.maps => Icons.map_rounded,
  AppCategory.productivity => Icons.work_rounded,
  AppCategory.accessibility => Icons.accessibility_new_rounded,
  AppCategory.communication => Icons.forum_rounded,
  AppCategory.browser => Icons.public_rounded,
  AppCategory.shopping => Icons.shopping_bag_rounded,
  AppCategory.finance => Icons.account_balance_wallet_rounded,
  AppCategory.tools => Icons.build_rounded,
  AppCategory.system => Icons.settings_rounded,
  AppCategory.launcher => Icons.home_rounded,
  AppCategory.education => Icons.school_rounded,
  AppCategory.health => Icons.favorite_rounded,
  _ => Icons.apps_rounded,
};

/// Bekannte Apps, die oft keine (oder eine unpassende) Kategorie angeben.
/// Schlüssel = Paketname oder Anfang davon (endet dann mit ".").
const knownApps = <String, int>{
  // Kommunikation
  'com.whatsapp': AppCategory.communication,
  'com.whatsapp.w4b': AppCategory.communication,
  'org.telegram.': AppCategory.communication,
  'org.thoughtcrime.securesms': AppCategory.communication, // Signal
  'com.discord': AppCategory.communication,
  'com.facebook.orca': AppCategory.communication, // Messenger
  'com.skype.raider': AppCategory.communication,
  'com.microsoft.teams': AppCategory.communication,
  'us.zoom.videomeetings': AppCategory.communication,
  'com.slack': AppCategory.communication,
  'ch.threema.app': AppCategory.communication,
  'com.google.android.apps.messaging': AppCategory.communication,
  'com.samsung.android.messaging': AppCategory.communication,
  'com.google.android.dialer': AppCategory.communication,
  'com.samsung.android.dialer': AppCategory.communication,
  'com.google.android.gm': AppCategory.communication,
  'com.microsoft.office.outlook': AppCategory.communication,
  'de.gmx.mobile.android.mail': AppCategory.communication,
  'de.web.mobile.android.mail': AppCategory.communication,
  'com.google.android.contacts': AppCategory.communication,
  // Soziale Medien
  'com.instagram.android': AppCategory.social,
  'com.instagram.barcelona': AppCategory.social, // Threads
  'com.facebook.katana': AppCategory.social,
  'com.snapchat.android': AppCategory.social,
  'com.twitter.android': AppCategory.social,
  'com.reddit.frontpage': AppCategory.social,
  'com.pinterest': AppCategory.social,
  'com.linkedin.android': AppCategory.social,
  'com.bereal.ft': AppCategory.social,
  'org.joinmastodon.android': AppCategory.social,
  'xyz.blueskyweb.app': AppCategory.social,
  'com.tumblr': AppCategory.social,
  // Video & Streaming
  'com.zhiliaoapp.musically': AppCategory.video, // TikTok
  'com.ss.android.ugc.trill': AppCategory.video,
  'com.google.android.youtube': AppCategory.video,
  'com.netflix.mediaclient': AppCategory.video,
  'com.amazon.avod.thirdpartyclient': AppCategory.video,
  'com.disney.disneyplus': AppCategory.video,
  'tv.twitch.android.app': AppCategory.video,
  'de.zdf.android.mediathek': AppCategory.video,
  'de.swr.avp.ard': AppCategory.video,
  'com.joyn.android': AppCategory.video,
  'de.rtl.plus': AppCategory.video,
  'com.wbd.stream': AppCategory.video,
  'com.crunchyroll.crunchyroid': AppCategory.video,
  // Musik & Audio
  'com.spotify.music': AppCategory.audio,
  'com.google.android.apps.youtube.music': AppCategory.audio,
  'com.amazon.mp3': AppCategory.audio,
  'com.apple.android.music': AppCategory.audio,
  'deezer.android.app': AppCategory.audio,
  'com.soundcloud.android': AppCategory.audio,
  'com.audible.application': AppCategory.audio,
  'fm.castbox.audiobook.radio.podcast': AppCategory.audio,
  'au.com.shiftyjelly.pocketcasts': AppCategory.audio,
  'com.shazam.android': AppCategory.audio,
  // Browser
  'com.android.chrome': AppCategory.browser,
  'org.mozilla.': AppCategory.browser,
  'com.brave.browser': AppCategory.browser,
  'com.opera.': AppCategory.browser,
  'com.microsoft.emmx': AppCategory.browser,
  'com.sec.android.app.sbrowser': AppCategory.browser,
  'com.duckduckgo.mobile.android': AppCategory.browser,
  'com.vivaldi.browser': AppCategory.browser,
  // Fotos & Kamera
  'com.google.android.apps.photos': AppCategory.image,
  'com.google.android.GoogleCamera': AppCategory.image,
  'com.android.camera': AppCategory.image,
  'com.sec.android.app.camera': AppCategory.image,
  'com.sec.android.gallery3d': AppCategory.image,
  // Navigation & Reisen
  'com.google.android.apps.maps': AppCategory.maps,
  'de.hafas.android.db': AppCategory.maps,
  'com.waze': AppCategory.maps,
  'com.ubercab': AppCategory.maps,
  'com.booking': AppCategory.maps,
  'com.airbnb.android': AppCategory.maps,
  // Shopping
  'com.amazon.mShop.android.shopping': AppCategory.shopping,
  'com.ebay.mobile': AppCategory.shopping,
  'de.zalando.mobile': AppCategory.shopping,
  'com.einnovation.temu': AppCategory.shopping,
  'com.zzkko': AppCategory.shopping, // Shein
  'com.alibaba.aliexpresshd': AppCategory.shopping,
  'com.ebay.kleinanzeigen': AppCategory.shopping,
  'de.lieferando.app': AppCategory.shopping,
  // Finanzen
  'com.paypal.android.p2pmobile': AppCategory.finance,
  'de.number26.android': AppCategory.finance,
  'de.traderepublic.app': AppCategory.finance,
  'com.starfinanz.smob.android.sfinanzstatus': AppCategory.finance,
  'de.dkb.portalapp': AppCategory.finance,
  'de.comdirect.app': AppCategory.finance,
  // Nachrichten
  'de.spiegel.android.app.spon': AppCategory.news,
  'de.tagesschau': AppCategory.news,
  'com.google.android.apps.magazines': AppCategory.news,
  // Produktivität
  'com.google.android.calendar': AppCategory.productivity,
  'com.google.android.keep': AppCategory.productivity,
  'com.google.android.apps.docs': AppCategory.productivity,
  'com.microsoft.office.': AppCategory.productivity,
  'com.notion.id': AppCategory.productivity,
  'com.todoist': AppCategory.productivity,
  'com.google.android.apps.tasks': AppCategory.productivity,
  // Lernen
  'com.duolingo': AppCategory.education,
  'com.anki': AppCategory.education,
  'com.ichi2.anki': AppCategory.education,
  // Sport & Gesundheit
  'com.strava': AppCategory.health,
  'com.google.android.apps.fitness': AppCategory.health,
  'com.sec.android.app.shealth': AppCategory.health,
  'com.runtastic.android': AppCategory.health,
  // Werkzeuge
  'com.getaddicted.app': AppCategory.tools, // diese App
  'com.google.android.googlequicksearchbox': AppCategory.tools,
  'com.google.android.deskclock': AppCategory.tools,
  'com.google.android.calculator': AppCategory.tools,
  'com.google.android.apps.translate': AppCategory.tools,
  'com.google.android.documentsui': AppCategory.tools,
  'com.google.android.apps.nbu.files': AppCategory.tools,
  'com.google.android.apps.wellbeing': AppCategory.tools,
  // System
  'com.android.settings': AppCategory.system,
  'com.android.vending': AppCategory.system, // Play Store
  'com.google.android.permissioncontroller': AppCategory.system,
  'com.android.systemui': AppCategory.system,
  'com.google.android.inputmethod.latin': AppCategory.system, // Gboard
  'com.google.android.gms': AppCategory.system,
  'android': AppCategory.system,
};

/// Regeln auf Teile des Paketnamens, wenn nichts anderes passt.
const _keywordRules = <(String, int)>[
  ('launcher', AppCategory.launcher),
  ('browser', AppCategory.browser),
  ('messenger', AppCategory.communication),
  ('messag', AppCategory.communication),
  ('.chat', AppCategory.communication),
  ('mail', AppCategory.communication),
  ('dialer', AppCategory.communication),
  ('game', AppCategory.game),
  ('music', AppCategory.audio),
  ('podcast', AppCategory.audio),
  ('radio', AppCategory.audio),
  ('video', AppCategory.video),
  ('stream', AppCategory.video),
  ('camera', AppCategory.image),
  ('gallery', AppCategory.image),
  ('photo', AppCategory.image),
  ('maps', AppCategory.maps),
  ('navi', AppCategory.maps),
  ('bank', AppCategory.finance),
  ('wallet', AppCategory.finance),
  ('shop', AppCategory.shopping),
  ('news', AppCategory.news),
  ('fitness', AppCategory.health),
  ('health', AppCategory.health),
  ('keyboard', AppCategory.system),
  ('inputmethod', AppCategory.system),
];

/// Rolle laut System (siehe UsageCollector.roleHints in Kotlin).
const _hintCategories = {
  'game': AppCategory.game,
  'browser': AppCategory.browser,
  'audio': AppCategory.audio,
  'communication': AppCategory.communication,
  'image': AppCategory.image,
  'maps': AppCategory.maps,
  'productivity': AppCategory.productivity,
  'tools': AppCategory.tools,
};

/// Wörter im angezeigten App-Namen (klein geschrieben, mit Leerzeichen davor).
const _labelRules = <(String, int)>[
  ('browser', AppCategory.browser),
  ('music', AppCategory.audio),
  ('musik', AppCategory.audio),
  ('radio', AppCategory.audio),
  ('podcast', AppCategory.audio),
  ('hörbuch', AppCategory.audio),
  ('video', AppCategory.video),
  (' tv', AppCategory.video),
  ('mediathek', AppCategory.video),
  ('messenger', AppCategory.communication),
  ('chat', AppCategory.communication),
  ('mail', AppCategory.communication),
  ('telefon', AppCategory.communication),
  ('kamera', AppCategory.image),
  ('camera', AppCategory.image),
  ('foto', AppCategory.image),
  ('photo', AppCategory.image),
  ('galerie', AppCategory.image),
  ('karte', AppCategory.maps),
  ('maps', AppCategory.maps),
  ('navi', AppCategory.maps),
  ('bahn', AppCategory.maps),
  ('bank', AppCategory.finance),
  ('wallet', AppCategory.finance),
  ('shop', AppCategory.shopping),
  ('news', AppCategory.news),
  ('nachrichten', AppCategory.news),
  ('zeitung', AppCategory.news),
  ('wetter', AppCategory.tools),
  ('weather', AppCategory.tools),
  ('fitness', AppCategory.health),
  ('sport', AppCategory.health),
  ('game', AppCategory.game),
  ('spiel', AppCategory.game),
];

/// Kategorie einer App, in dieser Reihenfolge (erster Treffer zählt):
/// 1. vom Nutzer gewählt, 2. Startbildschirm, 3. bekannte App,
/// 4. Angabe des Entwicklers bei Android (appCategory),
/// 5. Rolle laut System (Browser, Musik-Player, SMS, Kamera, Spiel, ...),
/// 6. Wörter im Paketnamen, 7. Wörter im App-Namen, 8. System-App,
/// sonst "Sonstige".
///
int resolveCategory(String package, AppInfo? info, {int? userChoice}) {
  if (userChoice != null) return userChoice;
  if (info?.isLauncher ?? false) return AppCategory.launcher;
  final known =
      knownApps[package] ??
      knownApps.entries
          .where((e) => e.key.endsWith('.') && package.startsWith(e.key))
          .map((e) => e.value)
          .firstOrNull;
  if (known != null) return known;
  final android = info?.category ?? AppCategory.unknown;
  if (android != AppCategory.unknown) return android;
  final hint = _hintCategories[info?.hint];
  if (hint != null) return hint;
  final lower = package.toLowerCase();
  for (final (word, cat) in _keywordRules) {
    if (lower.contains(word)) return cat;
  }
  final label = ' ${info?.label.toLowerCase() ?? ''}';
  for (final (word, cat) in _labelRules) {
    if (label.contains(word)) return cat;
  }
  if (info?.isSystem ?? false) return AppCategory.system;
  return AppCategory.unknown;
}

/// Kurzvideo-Apps, die als Video eingeordnet sind, aber zum Scrollen
/// gemacht sind (TikTok).
const _scrollVideoApps = {'com.zhiliaoapp.musically', 'com.ss.android.ugc.trill'};

/// Zählt die App für Scroll-Marathons? Social Media (Instagram, Snapchat,
/// Reddit, X …) und TikTok.
bool isScrollApp(String pkg, int category) =>
    category == AppCategory.social || _scrollVideoApps.contains(pkg);
