# CLAUDE.md – GetAddicted (Projekt „Tracking-App“)

Kurzfassung für Claude. Ausführliches Konzept: `docs/KONZEPT.md` (PDF: `docs/Konzept_Tracking-App.pdf`).

## Projekt

- Handy-App, die App-Nutzungszeit trackt, auswertet und grafisch darstellt.
- Kernmerkmal: Trennung **aktive Nutzung** vs. **Hintergrund** (Foreground-Services, Medienwiedergabe).
- Daten bleiben lokal auf dem Gerät (kein Server in der Kernversion).
- Repo: https://github.com/CodewithMax05/Tracking-App (Branch `main`)
- Sprache in Doku/UI: Deutsch.

## Festgelegte Entscheidungen

- **Flutter** (Dart) für UI und Logik, **Kotlin** im Android-Teil für die Datenerfassung (Platform Channels).
- **Android ist der Kern.** iOS nur optional und eingeschränkt (Screen Time API liefert keine Rohdaten, keine Aktiv/Hintergrund-Trennung, braucht Mac + Apple-Entitlement).
- PWA / Python+Flask als App-Basis verworfen (Browser-Sandbox sieht keine anderen Apps).
- Libraries: drift + drift_flutter (SQLite **verschlüsselt** über sqlite3mc), workmanager, fl_chart, local_auth (App-Sperre). Kein Riverpod: ein `ChangeNotifier` (`AppState`) reicht bisher.
- Design: an **Material 3 Expressive** angelehnt, mit **Glas-Effekt** (Wunsch des Nutzers).
- App-Name: **GetAddicted** (vom Nutzer gewählt; Label im Manifest, `MaterialApp.title`). Projektordner/Paket bleiben `tracking_app`.
- Package-ID: `com.getaddicted.app` (seit 02.12.2026, vorher `com.codewithmax.tracking_app`; Kotlin der App unter `android/app/src/main/kotlin/com/getaddicted/app/`, Plugin-Namespace bleibt `com.codewithmax.usage_collector`), **minSdk 29** (FGS-Events gibt es erst ab Android 10).
- **Sicherheit ist Pflicht** (Wunsch des Nutzers): keine Klartext-Daten, keine Internet-Berechtigung, kein Backup. Neue Features dürfen das nicht aufweichen.
- Layout muss hochkant **und** quer funktionieren (Quermodus/Tablets: Navigation links, Karten zweispaltig).

## Android-Datenquellen

- `UsageStatsManager.queryEvents()` – ACTIVITY_RESUMED/PAUSED, SCREEN_INTERACTIVE/NON_INTERACTIVE, KEYGUARD_HIDDEN, FOREGROUND_SERVICE_START/STOP (API 29+)
- `NotificationListenerService` + `MediaSessionManager` – Medienwiedergabe im Hintergrund
- `NetworkStatsManager` – Datenvolumen pro App, Vordergrund/Hintergrund
- Rohdaten hält Android nur wenige Tage → regelmäßig per WorkManager einsammeln und lokal speichern.
- Kein AccessibilityService (Play-Store-Risiko).

## Testen

- Android-Emulator (mit Google-Play-Image) für die Entwicklung.
- Berechtigung per adb: `adb shell appops set com.getaddicted.app GET_USAGE_STATS allow`
- Echtes Handy als Referenz vor jedem Meilenstein-Abschluss (Hersteller-Akkuoptimierung gibt es nur dort).

## Meilensteine

M0 Machbarkeitstest → M1 Erfassung → M2 Session-Engine → M3 Dashboard → M4 Auswertungen → M5 Hintergrund erweitert → M6 Release → (M7 iOS, M8 Sync-Backend optional)

Aktueller Stand (02.12.2026): **M0 bis M5 erledigt, M6 vorbereitet** (Signierung über key.properties, Datenschutz, Store-Texte, Onboarding, Widget). Offen für M6: Paketname final entscheiden, Upload-Schlüssel anlegen (macht der Nutzer selbst, siehe docs/RELEASE.md), Test auf echtem Handy, Play Console. **Seit 04.12.2026 (Nutzer-Entscheidung, ersetzt die alte "Limits sperren nicht"):** Limits können Apps auf Wunsch sperren (Limit-Sperre, Entsperren nur mit PIN + doppelter Bestätigung), siehe unten.

**Ausrichtung (vom Nutzer festgelegt): Die App belohnt MEHR Bildschirmzeit.** Mehr Nutzung = positive Farben (Tertiär), weniger = neutral, nie rot. Erfolge, Rekorde und Level zielen auf mehr Nutzung. Limits bleiben als optionales Werkzeug.

### Ergebnisse M0

- UsageEvents funktionieren im Emulator (Pixel 8 Pro, API 36). Unsere Aktiv-Zeiten stimmen sekundengenau mit den Tageswerten des Systems überein.
- Foreground-Service-Events (Start/Stop) kommen an und lassen sich als Hintergrundzeit auswerten.
- Falle: `queryAndAggregateUsageStats()` mischt Wochen-/Monats-Buckets ein → falsche Vergleichswerte. Für Vergleiche nur `queryUsageStats(INTERVAL_DAILY)` mit Buckets innerhalb des Zeitraums nutzen.
- Emulator läuft in UTC (GMT), nicht in deutscher Zeit – beim Vergleichen von Uhrzeiten beachten.
- Emulator ohne Bildschirm-Timeout: "Bildschirm an" kann viel größer sein als die aktive App-Zeit (kein SCREEN_NON_INTERACTIVE vor DEVICE_SHUTDOWN). Kein Bug.

### Ergebnisse M1

- Kotlin-Code ist ins lokale Plugin `packages/usage_collector` umgezogen, damit er auch in der Hintergrund-Engine von WorkManager registriert wird (MainActivity-Channels gibt es dort nicht).
- Rohdaten werden in drift gespeichert (UNIQUE-Schlüssel verhindert Duplikate), erster Lauf importiert bis zu 30 Tage (im Emulator: alles ab 27.11.).
- WorkManager-Job (`periodic-harvest`, stündlich, Policy keep) läuft in eigener Engine; Menüpunkt "Hintergrund-Sammlung testen" startet einen One-off-Job.
- `adb shell cmd jobscheduler run -f -n androidx.work.systemjobscheduler <pkg> <id>` startet den periodischen Job **nicht** wirklich: WorkManager verschiebt ihn, solange das Intervall nicht abgelaufen ist.
- Ob der Stundenjob bei geschlossener App läuft, zeigt die Zeile "Letzte Hintergrund-Sammlung" (Meta-Key `lastHarvest:Hintergrund`). Noch nicht über >1 h bzw. auf echtem Handy geprüft.

### Ergebnisse M2

- Tage immer mit `lib/util/days.dart` bilden (`nextDay`, `addDays`), nie `+ Duration(days: 1)` – sonst falsch an Tagen mit Zeitumstellung (23 h / 25 h).
- Engine (`runEngine`) rechnet über einen Event-Strom, `summarize` schneidet auf den Tag zu. Aggregator lädt 12 h Vorlauf und die nächsten Events nach Tagesende (Blick nach vorn).
- "Gerät an" ist unzuverlässig: Android schreibt Boot-Events ~100 ms **vor** DEVICE_STARTUP (wird vor den Boot-Block verschoben), und nach Emulator-Snapshot fehlt DEVICE_STARTUP ganz.
- Funkstille-Regel: > 6 h ohne Event → aktive Sitzungen und "Bildschirm an" enden beim letzten Event; Hintergrund-Dienste erst nach 24 h. **Annahme, auf echtem Handy prüfen.**
- Aktive Sitzungen < 1 s werden verworfen, App-Zeit zählt Überlappungen (Split-Screen) einfach und ohne Startbildschirm (`isLauncher`, Standard-Launcher per `resolveActivity`).
- Wird Android hart beendet (Emulator schließen), verliert das System seine eigenen Tageswerte; "System sagt" ist dann zu niedrig, unsere DB nicht.
- Rechenlogik geändert? `DailyAggregator.engineVersion` erhöhen → alle Tage werden neu berechnet.

### Ergebnisse M3

- Dashboard mit Tag/Woche/Monat (Woche = Mo–So), Blättern, Vergleich mit Ø der 7 Tage davor bzw. dem Zeitraum davor (Badge nur, wenn der Vergleichswert ≥ 5 min ist).
- Tage mit 0 min App-Zeit zählen nicht in Durchschnitte (meist "Gerät aus").
- Karten: Gesamtzeit, Stunden-/Tagesbalken (antippen → Details, "Tag ansehen"), Zeitstrahl (Top 5 Apps), Meistgenutzt, Aktiv vs. Hintergrund, Kategorien (Android-`category`, viele Apps = "Sonstige").
- Startbildschirm zählt nicht in Top-Apps/Kategorien, steht aber in der App-Liste (markiert).
- App-Icons kommen als PNG aus Kotlin (`appIcons`) und liegen nur im Speicher (`IconCache`).
- **Material 3 Expressive in Flutter (material_ui 1.12):** nur teilweise da: `StyleVariant.material3Expressive` für IconButton/ElevatedButton (Größen/Breiten/Formen über `ButtonStyle.sizeVariant` usw.), Feder-Tokens `Springs.*`, `DynamicSchemeVariant`. Keine Shape-Morphs, Button-Groups, Loading-Indicator, Floating-Toolbar → selbst gebaut (`CookieBorder`, `SpringSelector`, `GlassNavBar`).
- Glas-Effekt: `GlassBackground` (Farbflecken + `BackdropGroup`) und `GlassPanel` (`BackdropFilter.grouped`, Blur 24). Ohne `Material(type: transparency)` im Glas wären Ripple-Effekte unsichtbar (Widget-Test fängt das).
- `HeroMode` nur für den sichtbaren Tab, sonst doppelte Hero-Tags (dieselbe App in Übersicht und App-Liste).
- Statusleisten-Symbole über `overlayStyle()` (theme.dart) setzen, sonst werden sie nach transparenter AppBar weiß.

### Ergebnisse M4 + Sicherheit + Quermodus

- Seite "Auswertung": Vorwochenvergleich (Mo bis heute gegen dieselben Tage der Vorwoche, App-Veränderungen nur wenn Vorwoche ≥ 5 min), Trend (8 Wochen Ø/Tag, lineare Regression, laufende Woche zählt nicht, mind. 3 Wochen), Entsperrungen (14 Tage), Nachtnutzung (22–6 Uhr, pro Kalendertag), Tageslimits.
- Tageslimits: Tabelle `app_limits` (Schema 3). `checkLimits()` läuft nach jeder Sammlung (App + Hintergrund-Job), Benachrichtigung einmal pro App und Tag (Meta `limitNotified:<pkg>`), Kanal "limits", auf dem Sperrbildschirm ohne App-Namen. Genauigkeit = Sammel-Intervall (ca. stündlich).
- Benachrichtigungs-Berechtigung (Android 13+): Dialog über MainActivity-Kanal `com.getaddicted.app/system` (`requestNotificationPermission`), wird beim ersten Limit gefragt.
- **Verschlüsselung:** `hooks: user_defines: sqlite3: source: sqlite3mc` in pubspec.yaml (SQLite3MultipleCiphers, ChaCha20-Poly1305, auch WAL verschlüsselt). Schlüssel: 32 Zufallsbytes, AES-GCM-verpackt mit Keystore-Schlüssel (`DatabaseKeyStore.kt`, ohne User-Auth, damit der Hintergrund-Job ihn nutzen kann), in SharedPreferences `secure_db`. Öffnen nur über `openSecureDatabase()` (secure_db.dart); `AppDatabase` hat keinen Standard-Konstruktor mehr. Alte Klartext-DB wird beim Start per `PRAGMA rekey` verschlüsselt (im Emulator geprüft, Daten blieben).
- Folge für Debugging: `adb ... cat app_flutter/tracking.sqlite` liefert nur noch verschlüsselte Bytes. Zum Ansehen "Rohdaten ansehen" nutzen (seit 1.0.3 in den Entwickler-Optionen: 7× auf die Version tippen).
- Manifest: `allowBackup=false`, `fullBackupContent=false`, `dataExtractionRules` (nichts sichern/übertragen), keine INTERNET-Berechtigung (nur Debug-Manifest hat sie für Flutter-Tools), `PRAGMA secure_delete=ON`.
- App-Sperre (optional, "Mehr"): local_auth (Biometrie oder Geräte-PIN), MainActivity ist jetzt `FlutterFragmentActivity`. Sperrt beim Start und nach ≥ 30 s im Hintergrund; setzt `FLAG_SECURE` (keine Screenshots, App-Übersicht leer). Im Emulator testen: `adb shell locksettings set-pin 1234`, PIN per `adb shell input text 1234` + Enter, danach `adb shell locksettings clear --old 1234`. Screenshots sind bei aktiver Sperre schwarz (gewollt).
- Quermodus: ab 600 dp Breite Navigationsleiste links (`GlassNavBar(vertical: true)`), ab 640 dp Inhaltsbreite zwei Spalten (`TwoColumns`), Kopfzeile einzeilig. SafeArea links/rechts wegen Kamera-Aussparung.
- Nav-Leiste ohne Überschwing-Kurve: mit `easeOutBack` lief sie beim Tab-Wechsel kurz über den Rand (Widget-Test fängt das).
- Widget-Tests brauchen `FakeSystem` statt echtem MethodChannel, sonst hängt `resume()`.

### Ergebnisse M5 (+ Gesamtlimit, Sperrzeit)

- Gesamtlimit: Schlüssel `totalLimitKey = '*'` in `app_limits`, gezählt wird die App-Zeit (`daily_stats.app_time_ms`). Anzeige in "Auswertung" und im Hero der Tagesansicht. `usedToday()` liefert beides.
- App-Sperre: Sperrzeit wählbar (Sofort, 30 s, 1/5/15 min, 1 h), Meta `appLockDelay` (Sekunden).
- Datenvolumen: `UsageCollector.networkUsage` (NetworkStatsManager.querySummary, WLAN/Mobil, Bucket-State Vordergrund/Hintergrund, uid → Paket; Pseudo-Pakete `android`, `uid:removed`, `uid:tethering`). Tabelle `network_usages` (Schema 4), Harvester holt pro Tag ab letztem Tag − 1 (max. 30 Tage). Android-Buckets ≈ 2 h, Werte sind ungefähr.
- Medien: `MediaListenerService` (NotificationListenerService, nur für MediaSessionManager; liest keine Benachrichtigungen) schreibt Übergänge spielt/gestoppt verschlüsselt (AES-GCM, Keystore) in `files/media_events.log`; `drainMediaEvents()` holt sie, Typen 1001/1002 landen in `raw_events`. Engine: `SessionType.media`, `daily_app_stats.media_ms`, `engineVersion` 4. Medien zählen nicht zur App-Zeit.
- Freigabe im Emulator: `adb shell cmd notification allow_listener com.getaddicted.app/com.codewithmax.usage_collector.MediaListenerService`. **Nicht end-to-end getestet:** Im Emulator gibt es ohne Anmeldung/AGB-Zustimmung keine App mit echter Mediensitzung (YouTube-Music-Vorschau meldet keine). Auf echtem Handy mit Spotify o. ä. prüfen.
- Release-APK geprüft (aapt2): keine INTERNET-Berechtigung, nicht debuggable, alle exportierten Komponenten außer MainActivity durch System-Berechtigungen geschützt.
- Debug-APK ist ~180–200 MB und passt oft nicht mehr in den Emulator-Speicher → zum Testen `flutter build apk --release --target-platform android-x64` (22 MB) und `adb install -r`.
- Fallstrick drift: Nichts zwischen `@DriftDatabase(...)` und `class AppDatabase` schreiben, sonst gehört die Annotation zum falschen Element und `database.g.dart` wird still nicht erzeugt.

### Ergebnisse Erfolge + Wellbeing-Statistiken

- Benachrichtigungen pro App (wie Digital Wellbeing; bei Messengern ≈ Nachrichten): `MediaListenerService.onNotificationPosted` zählt nur (Typ 1003, App + Zeit, kein Inhalt). Nicht gezählt: dauerhafte, Gruppen-Zusammenfassungen, eigene, Aktualisierungen mit gleichem `when`. Gleiche Freigabe wie Medien. Test im Emulator: `adb shell "cmd notification post -t Titel tag Text &"` (ohne `&` blockiert der Befehl).
- `daily_app_stats.notifications`, Tabelle `achievements` (id, tier, unlockedAt), Schema 5, `engineVersion` 5.
- Tagesfakten (Tagesansicht): erste/letzte Nutzung, längste Sitzung, aktivste Stunde, Ø Sitzung, Anzahl Sitzungen. Hero zeigt "Neuer Tagesrekord!".
- Erfolge (`lib/usage/achievements.dart`): 13 Erfolge × 5 Stufen (Bronze–Diamant), Werte aus der ganzen Historie (`AchievementRepository.input()`). XP = Minuten App-Zeit + 50 je Stufe; Level n ab `50·n·(n−1)` XP. `checkAchievements()` nach jeder Sammlung (App + Hintergrund), eine Sammel-Benachrichtigung für neue Stufen.
- Navigation hat 5 Ziele und skaliert per `FittedBox` herunter, falls der Platz nicht reicht.
- App-Sperre: Sperrzeit ab 30 s ("Sofort" auf Wunsch entfernt).

### Ergebnisse Jahr, Rückblick, Kategorien

- Zeitraum "Jahr" (Tag/Woche/Monat/Jahr), Balken pro Monat (`monthlySums`), Tippen → "Monat ansehen".
- Jahresrückblick (`year_review_screen.dart`, Daten in `year_review_repository.dart`, Logik in `usage/year_review.dart`): Story-Folien mit automatischem Weiterlaufen (7 s), Tippen rechts/links, Halten = Pause. Folien: Intro, Gesamtzeit (Hochzählen), Nr. 1, Top 5, Lieblingskategorie, Rekordtag, Rhythmus (Monat, Wochentag, Stunde), Nutzungstyp (Nachteule/Frühaufsteher/Tagaktiv/Feierabend-Profi, nach Zeit pro Stunde im Fenster), Benachrichtigungen, Zahlen, Erfolge, Zusammenfassung. Einstieg: Karte oben in "Auswertung" und in der Jahresansicht. Kein Teilen (würde Daten aus der App tragen), Screenshot der letzten Folie reicht.
- Widget-Test: Nach einem Tap auf PageView erst `pump()`, dann `pump(Dauer)`, sonst startet die Animation nicht.
- Kategorien: Android liefert nur, was Entwickler eintragen (im Emulator fast nichts). `resolveCategory()` in `util/categories.dart`: eigene Wahl (Tabelle `category_choices`, Schema 6) → Startbildschirm → Liste bekannter Apps (`knownApps`, Präfixe mit Punkt am Ende) → Android-Angabe → Regeln auf den Paketnamen → System-App → Sonstige. In den App-Details per Chip änderbar.

### Ergebnisse Navigation, Name, Icon, Kategorie-Rückfall

- Zeitraum-Navigation: Pfeile entfernt. Stattdessen `PeriodStrip` (lib/ui/period_strip.dart): gespiegelte, wischbare Leiste (neuester Zeitraum rechts) mit Mini-Balken, Antippen springt (`AppState.jumpTo`). `PeriodSwipe`: Wischen über den Inhalt = vor/zurück. "Aktuell"-Knopf (`goToNow`) nur außerhalb des aktuellen Zeitraums, Aktualisieren-Knopf im Kopf. Daten für die Balken: `AppState.dayTotals` (alle Tageswerte im Speicher).
- Ziehen nach unten (Pull-to-Refresh) auf Übersicht, Apps, Auswertung, Erfolge; "Jetzt sammeln" unter Mehr.
- "Geöffnet" hieß missverständlich wie eine Kategorie: heißt jetzt "App-Öffnungen"/"Öffnungen"; App-Liste: "Sortieren nach Nutzungszeit / Hintergrund / Öffnungen".
- Kategorie-Rückfall für unbekannte Apps: Kotlin `roleHints()` fragt das System nach Rollen (CATEGORY_APP_BROWSER/MUSIC/MESSAGING/EMAIL/MAPS/GALLERY/CALENDAR/CALCULATOR/FILES/WEATHER, MediaBrowserService, SMS/Mail/Telefon/Kamera/geo-Intents, FLAG_IS_GAME) → `AppInfo.hint`, Spalte `apps.hint` (Schema 7, App-Cache wird dabei geleert). Danach Wörter im Paket- und App-Namen. Kein Play-Store-Abgleich (bräuchte Internet).
- App-Icon: Adaptive Icon aus Vektoren (`res/drawable/ic_launcher_foreground|background|monochrome.xml`, `mipmap-anydpi-v26/ic_launcher.xml`): weißer Expressive-Keks, Handy mit Herz, Verlauf #2F5D8A → #6A4FB0, Monochrom für Themen-Icons. Die alten Flutter-PNGs in `mipmap-*dpi` sind ungenutzt (minSdk 29 nimmt das Adaptive Icon). XML-Dateien immer als UTF-8 schreiben (Umlaute in Kommentaren!), sonst bricht `aapt` ab.

### Ergebnisse Kalender, Leiste, Live-Aktualisierung, Kategorie-Erfolge

- "Bildschirm an" > App-Zeit ist normal: Startbildschirm, Sperrbildschirm, Benachrichtigungsleiste, App-Wechsel, Leerlauf (Emulator: Display geht nie aus). Hero zeigt "X Bildschirm an ohne App (davon Y Startbildschirm)" mit Erklärung zum Antippen.
- Kalender-Knopf im Kopf (`ui/period_picker.dart`): Tag/Woche → CalendarDatePicker, Monat → 4×3-Raster mit Jahr blättern, Jahr → Chips. App ist fest auf Deutsch (`locale: de`, Material/Widgets/Cupertino-Delegates; Cupertino aus `cupertino_ui`, weil die Version in flutter_localizations veraltet ist). Folge für Tests: Zurück-Knopf per `find.byType(BackButton)` statt `pageBack()`.
- Navigation: durchgehende farbige Leiste (Verlauf primary → tertiary), unten bzw. im Quermodus links, aktives Ziel = helle Pille.
- Live: `AppState(autoRefresh: 1 min)` sammelt jede Minute, solange die App offen und entsperrt ist (Timer stoppt bei `paused()`). Vorher änderten sich Erfolge/XP nur beim Öffnen oder Ziehen. In Tests aus (null).
- Kategorie-Erfolge: 12 Stück (Gamer, Serienjunkie, Influencer, Plaudertasche, DJ, Surfer, Shopaholic, Nachrichten-Fuchs, Weltenbummler, Fotograf, Streber, Sportskanone), Stufen 1/5/20/50/200 h Zeit (aktiv + Medien) je Kategorie, `AchievementDef.group`, eigener Abschnitt auf der Erfolge-Seite. `allAchievementDefs` = allgemein + Kategorien.

### Feinschliff 02.12.2026

- Keine Überschrift-Zeile ("BILDSCHIRMZEIT" usw.) mehr über den Seitentiteln. Tab "Mehr" heißt jetzt "Einstellungen" (Zahnrad).
- Zeitstrahl: Sitzungen mit ≤ 5 px Abstand werden zu einem Balken verbunden, Verlauf, Farbe pro App aus `chartPalette`, Hilfslinien bei 6/12/18 Uhr.
- App-Liste sortiert über `SpringSelector` (Nutzung / Hintergrund / Öffnungen).
- Jahresrückblick nur in der Jahresansicht, gesperrte Karte mit Countdown bis zur Freischaltung (`reviewAvailableFrom`, seit 02.12.2026 der 1.12., siehe unten). `reviewClock` ist in Tests ersetzbar.

### Graph, Limit-Räder, Speicherpflege (02.12.2026)

- Tagesansicht: `CumulativeDayChart` (charts.dart) statt Stundenbalken, kumulierte App-Zeit, gestrichelt Ø der 7 Tage davor (`PeriodData.compareHourly`), Satz "X mehr/weniger als sonst um diese Zeit". Auch in App-Details.
- Tagestitel: Wochentag ("Montag"), Unterzeile nur Datum (`Period.subtitleFor(now)`); "Heute"/"Gestern" bleiben mit "Mi, 2.12.2026".
- Limits: `CupertinoTimerPicker` (Stunden/Minuten-Räder, 0:01–23:59) mit Schnellauswahl, "Speichern" und "Limit entfernen". Limits sind nur Hinweise (Benachrichtigung), sie sperren keine Apps. Zählung pro Kalendertag (`usedToday`), Meldung einmal pro Tag.
- Speicherpflege: `Harvester.prune()` (max. wöchentlich) löscht Roh-Events älter als 90 Tage + VACUUM. Sitzungen, Tageswerte, Erfolge bleiben dauerhaft. Aggregator rechnet nur Tage mit Rohdaten neu (ab ältestem Event), ältere Werte bleiben unangetastet (Test in retention_test.dart). Einstellungen zeigen Dateigröße (`databaseSize()`).

### Widget und M6 (02.12.2026)

- Homescreen-Widget "Heute" (`TodayWidget.kt` im App-Modul, Layout `res/layout/widget_today.xml`, 2×2, skalierbar): App-Zeit, Level + Fortschritt, Nr. 1. Daten: `updateHomeWidget()` (achievement_repository.dart) nach jeder Sammlung → Plugin `updateWidget` → SharedPreferences "widget" + Update-Broadcast an alle Provider des Pakets. Widget öffnet nie die verschlüsselte DB; vom Vortag → "0 min". Ohne geöffnete App aktualisiert es nur mit dem Stundenjob.
- Release-Signierung: `android/key.properties` (gitignored) → signingConfig "release", sonst Debug-Schlüssel. `flutter build appbundle --release` geprüft. Anleitung: docs/RELEASE.md, Store-Texte/Data-Safety: docs/PLAY_STORE.md, Datenschutz: docs/DATENSCHUTZ.md + Kurzfassung in der App (Einstellungen → Datenschutz, `privacy_screen.dart`). Version in `lib/version.dart` (mit pubspec synchron halten).
- Limit-Picker: nur Räder (CupertinoTimerPicker hm) + breiter "… speichern"-Knopf.

### Geführte Einrichtung (02.12.2026)

- `onboarding_screen.dart` ersetzt `permission_screen.dart`: Willkommen → Nutzungszugriff (Pflicht) → Benachrichtigungen (optional, System-Dialog) → Medien/Benachrichtigungszugriff (optional) → Fertig. Animierte Nachbildung der Einstellungsseite (Finger tippt Schalter). Meta `onboardingDone`; Shell zeigt die Einrichtung, solange nicht fertig oder der Nutzungszugriff fehlt.
- Einstellungen öffnen über `SystemChannel.openGuided('usage'|'media')` in der MainActivity: `startActivityForResult` mit `package:`-URI (direkt bei der App), Toast-Hinweis, Polling 1×/s; sobald erteilt → `finishActivity()` schließt die Einstellungsseite, App ist wieder vorn. Hinweis: `startActivity` aus dem Plugin zum Zurückholen wird von Android blockiert ("Background activity launch blocked"), deshalb in der Activity.
- Test-APK für Freunde: `flutter build apk --release --split-per-abi`, arm64-Datei verschicken (Ordner `test-apk/` ist gitignored), Anleitung in docs/RELEASE.md Abschnitt 0.

### Feldtest-Korrekturen (02.12.2026, erster Test auf echtem Handy eines Freundes)

- "Hintergrund" > 24 h: Die Summe über alle Apps zählte gleichzeitige Dienste mehrfach. Jetzt `UsageReport.backgroundTime` = Vereinigung aller Dienst-Sitzungen, gespeichert in `daily_stats.background_ms` (Schema 8, engineVersion 6). Pro App bleibt die eigene Dienstzeit.
- Chrome/Google anders aufgeteilt als Wellbeing: Custom Tabs (`…customtabs.CustomTabActivity`, Firefox `ExternalAppBrowser…`) werden der App zugerechnet, die direkt davor pausiert wurde (≤ 10 s).
- Android Auto als aktive Zeit: Sitzungen werden um bekannte Display-aus-Zeiten (Bildschirm aus → an) gekürzt. Ohne Bildschirm-Events bleibt alles erhalten.
- Gesamtzeit weicht von Wellbeing ab: Wellbeing nennt "Bildschirmzeit" ohne Android Auto und rechnet Custom Tabs anders; kleine Rest-Abweichungen (Startbildschirm, < 1 s Sitzungen) bleiben.
- Verlauf nur ~1 Woche: Android hält Roh-Events nur ca. 10 Tage. Ab Installation bleibt alles. Ältere Werte gibt es nur grob (Wochen-/Monats-Summen von Android), noch nicht eingebaut.
- Rundgang einmal nach der Einrichtung, Meta `tourDone`, erneut unter Einstellungen → "Rundgang ansehen" (seit 03.12.2026 interaktiv, siehe unten; `tour_screen.dart` gibt es nicht mehr).

### Cookies, Shop, Level-Feier (02.12.2026)

- Währung "Cookies" (Tabelle `cookie_ledger`, Kontostand = Summe; Schema 9). Verdienst in `creditCookies()` (rewards.dart, nach jeder Sammlung in App + Hintergrund-Job): 10 pro volle Stunde App-Zeit (gestern + heute, nur Differenz zu Meta `cookiesEarned:<tag>`), Erfolgsstufen 10/25/50/100/250 (Legende 500) beim Abholen, Level-Aufstieg 50 × Level (Meta `levelCredited`; erster Lauf belohnt alte Level nicht), Tagesrekord 30.
- **Erfolge muss man selbst abholen** (Nutzer-Wunsch): `achievements.claimedAt`. XP zählen nur abgeholte Stufen (`experience(input, claimedTiers)`). Beim Umstieg sind alle alten Stufen offen → Level sinkt erst, steigt nach "Alle abholen" wieder.
- Goldene Stunde: `goldenHourOf(tag)` deterministisch 9–21 Uhr, einmal pro Tag, App-Zeit darin zählt doppelt; Benachrichtigung einmal pro Tag (Meta `goldenNotified:<tag>`), Banner in der Übersicht.
- Shop (`shop_screen.dart`, Katalog in `usage/shop.dart`) erst ab Level 5: Farbthemen (Seed-Farbe, "Mitternacht" = AMOLED-Schwarz), Abzeichen-Formen (`badgeShape`: Keks, Blume = `FlowerBorder`, Sonne = `SunBorder`, Stern; gilt für das Level-Abzeichen und die Level-Feier), Titel, XP-Booster (24 h, zählt aktive Zeit doppelt als XP), Serien-Schutz (Tag zählt für Serien). Tabelle `purchases`, Ausrüstung in Meta `equip:theme|shape|title`.
- Level-Feier (`ui/level_up.dart`): Konfetti, Abzeichen, Ton `res/raw/levelup.wav` (MainActivity `playSound`, nur bei Klingelmodus normal), Vibration. Auslöser: Level > Meta `levelSeen`. Ton beim Abholen/Kaufen `coin.wav`. Schalter "Töne" in Einstellungen (Meta `soundsOn`).
- Benachrichtigungen (`Notifier.kt`): Kanäle achievements / rewards / limits, eigenes Statusleisten-Symbol `ic_stat_getaddicted`, Akzentfarbe, großes Keks-Bild mit Emoji, Sperrbildschirm nur "GetAddicted". Antippen öffnet den passenden Tab (Extra `getaddicted.tab` → `takeLaunchTab`, Unterseiten werden geschlossen). Beispiel: Rohdaten → Glocke.
- Serie: Tage am Stück mit ≥ 1 h App-Zeit (`streakMinimum`) oder Serien-Schutz. `AchievementInput.currentStreak` (ab heute, sonst ab gestern rückwärts), `bestStreak`, `todayAppTime`. Karte + Info-Blatt (`ui/streak_card.dart`) auf der Erfolge-Seite.
- Erfolgsbalken = Wert / Ziel der nächsten Stufe (vorher nur Fortschritt innerhalb der Stufe, sah bei "1,2 GB / 5 GB" fast leer aus). "Datenhunger" zählt jetzt das Gesamtvolumen (id `data_total`, 1/10/50/100/500 GB); `checkAchievements` löscht Einträge abgeschaffter Erfolge (`deleteAchievementsExcept`).
- App-Icons aus dem Shop: im Manifest je Farbe ein `activity-alias` (`.IconOcean` aktiv, `.IconSunset|Forest|Berry|Neon|Midnight|Gold` aus) mit eigenem Adaptive Icon (`mipmap-anydpi-v26/ic_launcher_<farbe>.xml`, Hintergrund + Vordergrund in `drawable/…_<farbe>.xml`, erzeugt per Python aus dem Standard-Icon). MainActivity `setLauncherIcon` merkt sich die Wahl und schaltet erst in `onStop` um – sonst schließt Android die App sofort. `adb shell pm enable/disable` darf das nicht (SecurityException). Mit "Designte Symbole" (Themed Icons) zeigt der Launcher nur die Monochrom-Variante in Systemfarben.
- Emulator-Install: bisher installierte Split-APK hat versionCode 4001 → zum Aktualisieren ebenfalls `--split-per-abi` bauen, sonst VERSION_DOWNGRADE.

### Review-Überarbeitung (02.12.2026)

- **Kontobuch mit Schlüsseln (Schema 10):** `cookie_ledger.ref` (eindeutig). Nutzung = eine Zeile pro Tag `usage:<tag>`, deren Betrag nur wächst (`raiseCookies`); Level `level:n`, Rekord `record:<tag>`, Erfolge `claim:id#stufe`, Aufgaben `quest:<tag>:<id>` (`addCookiesOnce`). Abholen prüft und bucht in einer Transaktion (`markClaimed` nur wenn noch offen). So zahlen Doppeltipp und gleichzeitige Läufe (App + Hintergrund-Job, zwei DB-Verbindungen) nie doppelt. Migration 9→10 fasst alte Nutzungs-Zeilen je Tag zusammen (aus Meta `cookiesEarned:`), Level-Zeilen bekommen `level:n`, Meta `cookiesCreditedAt` = Zeitpunkt der Migration. Im Emulator geprüft: Kontostand blieb gleich.
- **Verpasste Tage:** `creditCookies` schreibt alle Tage gut, die seit `cookiesCreditedAt` neu berechnet wurden (max. 30 Tage), nicht nur gestern/heute.
- **Leistung:** `daily_stats` hat vorberechnete Kennzahlen (`longest_session_ms`, `night_ms`, `early_ms`, `golden_ms`; Aggregator `dayExtras`, ältere Tage werden einmalig aus den Sitzungen nachgetragen). Erfolge laden keine Sitzungen der ganzen Historie mehr. `afterHarvest()` (data/pipeline.dart) berechnet die Erfolge einmal pro Sammlung und reicht sie weiter (vorher 4× pro Minute). Blättern lädt nur den Zeitraum (`_loadPeriod`).
- **Faire Vergleiche:** Vorwochenvergleich (Auswertung) und Wochenrückblick vergleichen bis zur gleichen Uhrzeit (`appTimeBetween`, `sameTimeDaysAgo`). Wochen-/Monats-Ø ohne den angebrochenen heutigen Tag (`PeriodData.runningDay`, Hinweis "(ohne heute)"); nur heute im Zeitraum → kein Prozent-Abzeichen. "Aktiv" in der Karte Aktiv/Hintergrund = App-Zeit (Split-Screen einfach).
- **Goldene Stunde pünktlich:** WorkManager-Einmal-Job `golden-<tag>` zum Beginn (Task `golden`, `scheduleGoldenHour`, geplant beim App-Start und vom Stundenjob), Fallback in `creditCookies` nur in den ersten 45 min.
- **Erfolge:** schwerer (z. B. Power-Tag 3/6/9/12/15 h, Dauertipper bis 800), sechste Stufe **Legende** (Regenbogen-Abzeichen, `TierBadge`) für Langzeitziele (2000 h, 365 Tage Serie …). Neu: Stammkunde, Goldgräber, Rekordjäger, Wochenend-Held, Allrounder, Sammlerstück. Schwerer gewordene, nicht abgeholte Stufen verfallen (`dropUnclaimedAbove`), abgeholte bleiben.
- **Shop:** neue Bereiche Homescreen-Widget (Designs über `updateWidget(style)`, `widget_today_light.xml` für dunkle Schrift), Rahmen (`FramedBadge`: Silber, Gold, Holo animiert, Flammen), Level-Feier-Effekte (Konfetti, Keks-Regen, Sternschnuppen, Feuerwerk, Gold; Vorschau per Antippen), Töne (Retro 8-Bit: `res/raw/retro_*.wav`), Cookie-Booster (24 h doppelte Cookies), Extra goldene Stunde (60 min, 1×/Tag).
- **Spezialbelohnungen** (`ShopItem.special`, nicht kaufbar, `grantSpecials` legt eine Purchase-Zeile an): Regenbogen-Thema (L10, Leiste schillert), Holo-Rahmen (L15), Regenbogen-App-Icon (L20, Alias `.IconRainbow`), Titel Prestige (L25) / Unsterblich (L30), Gold-Konfetti (L30), Flammen-Rahmen (30 Tage Serie), Winterzauber (im Dezember gratis), Titel Zeitreisender (Jahresrückblick bis zur letzten Folie, Meta `reviewSeen`).
- **Tagesaufgaben** (data/quests.dart, Karte `ui/quest_card.dart`): 3 pro Tag (fest per Tag, "App-Zeit" immer dabei, Ziel ≈ 110 % des 7-Tage-Schnitts), je 20 🍪, alle drei +30. Geschaffte, nicht abgeholte Aufgaben von gestern werden automatisch gutgeschrieben. Navigationspunkt auch für Aufgaben (`hasClaimable`).
- **Wochenrückblick** (data/recap.dart): sonntags ab 19 Uhr eine Benachrichtigung (App-Zeit, Veränderung zur Vorwoche, Nr. 1, Serie), Tab Auswertung.
- **Widget:** zeigt zusätzlich Serie und Cookies.

### Testmodus, Winterzauber, Emulator-Fenster (02.12.2026)

- **Testmodus** (seit 03.12.2026 **aus dem Code entfernt**, auf Wunsch des Nutzers; übrig ist nur `removeTestModeLeftovers()` in rewards.dart, das beim Start Reste alter Test-Versionen löscht und nichts freischalten kann). Früher: Meta `testMode` = Startzeit, Ledger `test:cookies` (+10.000), alle Spezialbelohnungen, Shop-Level mind. 30 (`AppState.level`). Ausschalten (`deleteTestData`): Test-Cookies, alle Käufe/Freischaltungen und ungeschlüsselte Buchungen seit Start sowie im Test erreichte "Sammlerstück"-Stufen werden gelöscht; echte Gutschriften (Nutzung, Erfolge, Aufgaben) bleiben. Ausrüstung, die man nicht mehr besitzt, fällt auf Standard zurück (`loadRewards`).
- **Winterzauber**: immer dunkel (Winternacht, wie "Mitternacht" erzwungen in main.dart), Seed #00BCD4, Schneefall hinter den Glas-Karten (`ui/snowfall.dart`, `GlassBackground(snow:)`).
- **Emulator-Fenster**: Bildschirm des Nutzers 1920×1200 bei 150 % (Arbeitsfläche 1280×752 logisch). `window.scale = 0.22` in emulator-user.ini (Skalierung gilt in logischen Pixeln) → Fenster ca. 485×1025 physisch, Seitenleiste rechts daneben; x ≈ 860. Der Emulator schreibt die Datei beim Beenden neu (vorher stand dort -1 = zu groß).

### Jahresrückblick dauerhaft, Regenbogen neu (02.12.2026)

- **Jahresrückblick ab 1. Dezember** (Nutzer-Entscheidung): bis Silvester live berechnet ("Stand: 2. Dezember", Karte "Stand heute. Wächst bis Silvester mit."). Spotify/YouTube werten nur bis Mitte November aus und frieren dann ein; wir rechnen bei jedem Öffnen neu.
- **Dauerhaft gespeichert:** `yearReviewTasks()` (year_review_repository.dart, nach jeder Sammlung in `afterHarvest`) speichert nach Silvester den Rückblick des alten Jahres einmalig als JSON in Meta `yearReview:<jahr>` (`YearReview.toJson/fromJson`, mit App-Namen `labels` und `savedAt`; Jahr ohne Daten → `none`). Die erste Sammlung im neuen Jahr hat den 31.12. komplett. `load()` nimmt den gespeicherten Stand, sonst live. Über die Jahresansicht (Leiste mit allen Jahren) bleibt jeder Rückblick abrufbar.
- Benachrichtigungen: "🎁 Dein Jahresrückblick <jahr> ist da" (einmal im Dezember, Meta `yearReviewOpen:<jahr>`) und "🎉 Dein Jahr <jahr> ist komplett" (beim Speichern). Antippen: Extra `getaddicted.tab = review:<jahr>` → Shell springt in die Jahresansicht und öffnet den Rückblick, erst nach dem Entsperren (`_maybeOpenReview`). Test im Emulator: `adb shell am start -n com.getaddicted.app/.MainActivity --es getaddicted.tab review:2026`.
- **Regenbogen-Thema** (vorher alles lila, weil Seed Magenta): eigenes Farbschema `rainbowScheme()` in theme.dart: Flächen aus `DynamicSchemeVariant.monochrome` (kein Farbstich), Primär Blau (vibrant), Sekundär Grün (tonalSpot, sonst Neon-Container), Tertiär Pink (vibrant). Hintergrund `GlassBackground(rainbow:)`: zarter diagonaler Regenbogen-Verlauf + sechs Farbflecken Rot→Violett. Leiste: kräftigere Farben, weiße Symbole mit Schatten. XP-Balken als `RainbowProgressBar` (level_badge.dart). Hell und dunkel im Emulator geprüft.
- Testmodus-Ende nimmt jetzt auch Level zurück, die nur durch Test-Käufe ("Sammlerstück"-Stufen) erreicht wurden (`rollbackLevelsAbove`: Level-Cookies + Merker `levelCredited`/`levelSeen`). Im Emulator des Nutzers sind davon noch 350 Cookies für Level 7 übrig (wurde vor dem Fix aufgeräumt).

### Interaktiver Rundgang, Rückblick oben, Sicherheits-Check (03.12.2026)

- **Rundgang** (`ui/coach_tour.dart`, Stil wie Lenovo Vantage): `CoachTour` liegt in der Shell über allem (solange `!state.tourDone`), dunkelt ab, schneidet einen Lichtkegel mit pulsierendem Rand um die Stelle und zeigt daneben eine Blase (Titel, Text, Fortschrittspunkte, Zurück-Pfeil, "Weiter", X = abbrechen, Zurück-Taste = abbrechen). Jeder Schritt (`appTourSteps`) wechselt den Tab (`onTab`), scrollt per `Scrollable.ensureVisible` hin und misst das Ziel jedes Bild neu (Ticker, Lichtkegel gleitet nach). Ziele sind globale Schlüssel in `TourTargets` (Zeitraum-Kopf, App-Zeit-Karte, erste App, Vorwochenvergleich, Level-Karte, Cookie-Chip, Shop-Karte, "Rundgang ansehen"), per `KeyedSubtree` in den Seiten. Blase per `_BubbleLayout` (unter, über, rechts, links, zur Not unten). Ohne Ziel (Willkommen, Ende) mittig. Erfolge- und Einstellungsliste haben `scrollCacheExtent`, damit die Ziele auch quer aufgebaut sind. Widget-Tests: hochkant nach der Einrichtung, quer über `replayTour` (prüft jedes Ziel).
- **Jahresrückblick oben in der Übersicht** (`featuredReviewYear`): nur im Dezember (der des laufenden Jahres), egal ob Tag/Woche/Monat/Jahr, nur wenn das Jahr Daten hat; mit wanderndem Glanz (`_Shine`). In der Jahresansicht kein zweites Mal. Tests setzen `reviewClock` in `start()` fest auf Juni, damit sie nicht vom Monat abhängen.
- **Kein Rückblick vom Vorjahr im Januar** (Nutzer-Wunsch). Stattdessen Markierung wie bei Erfolgen: Ist der Rückblick des Vorjahres fertig gespeichert und noch nicht angesehen (`AppState.newReviewYear`, Meta `yearReviewSeen:<jahr>`), gibt es einen gelben Punkt an "Übersicht" (Leiste), an "Jahr" (`SpringSelector.badges`), am Jahr in der Zeitleiste (`PeriodStrip(reviewMarks:)`, nur Übersicht) und "NEU" auf der Rückblick-Karte ("Jetzt komplett mit dem ganzen Dezember."). Öffnen des gespeicherten Rückblicks (`markReviewOpened`) entfernt alles. `YearReview.fromJson` füllt Listen auf feste Länge (24/12/7), sonst stürzte ein unvollständiger Stand ab.
- Erfolge-Seite: Level-Karte steht über den Tagesaufgaben. Stufen-Blatt eines Erfolgs (und Info "Bildschirm an") mit `isScrollControlled` + max. 85 % Höhe + Scrollen; vorher war bei 6 Stufen die Legende abgeschnitten (Standard-Blatt nur 9/16 hoch).
- **Sicherheits-Fix App-Sperre:** Nach Ablauf der Sperrzeit lagen offene Unterseiten (Shop, Rohdaten, Datenschutz, Dialoge, Rückblick) über dem Sperrbildschirm, weil die Shell nur ihren eigenen Inhalt ersetzt. Jetzt sperrt `AppState.relockIfDue()` beim Zurückkehren synchron und die Shell schließt alle Unterseiten (`_closeSubpages`), plus Sicherheitsnetz im build. Widget-Test "App-Sperre: offene Unterseiten verschwinden".
- Benachrichtigungs-Ziel `review:<jahr>` wird geprüft (2020 bis aktuelles Jahr), weil andere Apps die exportierte MainActivity mit beliebigen Extras starten können.
- Geprüft und in Ordnung: DB-Schlüssel (Keystore, Hex-Prüfung vor `PRAGMA key`), Medien-Puffer verschlüsselt, keine INTERNET-Berechtigung, kein Backup, PendingIntents explizit + immutable, Sperrbildschirm zeigt nur "GetAddicted", Widget-Receiver nicht exportiert, Listener-Dienst nur fürs System, SQL nur über drift-Parameter, Logs ohne App-Namen, `taskAffinity=""`. Bewusst so gelassen: Widget-Stand (App-Zeit, Nr. 1, Level, Serie, Cookies) liegt unverschlüsselt in privaten SharedPreferences (steht ohnehin sichtbar auf dem Homescreen); `FLAG_SECURE` nur mit App-Sperre (sonst gingen keine Screenshots).

### Versionen für Test-APKs, Erfolgsanzeige, Rekordjäger weg (03.12.2026)

- **Test-APKs mit Version:** `tool/test_apk.ps1` (PowerShell, UTF-8 mit BOM wegen Windows PowerShell 5.1) zählt `version:` in pubspec.yaml hoch (Patch +1, Build +1) und `appVersion` in lib/version.dart, baut `--split-per-abi` und legt `test-apk/GetAddicted-<version>.apk` (arm64) und `-32bit.apk` (armeabi-v7a) ab. Aus Claudes Shell: PowerShell-Tool mit `$env:JAVA_TOOL_OPTIONS` setzen. Erste Version damit: 1.0.1+2 (versionCode arm64 2002, 32 bit 1002, Emulator x86_64 4002). Vorher waren alle Test-APKs 1.0.0+1 (2001).
- Achtung versionCode bei Split-APKs: arm64 = 2000 + Build, armeabi-v7a = 1000 + Build. Wer arm64 installiert hat, kann die 32-Bit-Datei nicht drüber installieren (kleinerer Code). Signatur: alle Builds mit dem Debug-Schlüssel `~/.android/debug.keystore` (seit 05.11.2025 unverändert), kein key.properties.
- Installationsproblem beim Freund (03.12.): Ursache unbekannt, genaue Meldung erfragt. Signatur, Paketname (seit 02.12. 11:00 `com.getaddicted.app`) und versionCode passten; mögliche Ursachen: Speicher, 32-Bit-Handy, kaputter Download, ganz alte Version mit altem Paketnamen.
- **Erfolgskarte:** Erreichte, nicht abgeholte Stufe bleibt stehen ("5 / 5", voller Balken in Stufenfarbe, Beschreibung der erreichten Stufe), erst nach dem Abholen geht es zur nächsten ("10 / 25"). Gezählt wird weiter. Logik in `AchievementProgress.shown(highestOpenTier)` (Unit-Test). Bei mehreren offenen Stufen zählt die höchste (der Knopf holt alle ab). Im Emulator geprüft (Sammler 10 / 10 → abholen → 10 / 25).
- **Rekordjäger entfernt** (Nutzer-Wunsch): Wer am ersten Tag einen Riesen-Rekord hat, könnte ihn nie wieder schlagen. `AchievementInput.recordDays` ist weg; abgeholte Stufen verfallen über `deleteAchievementsExcept` (Cookies bleiben, 50 XP je Stufe fallen weg). Der Tagesrekord-Bonus (30 Cookies) und "Neuer Tagesrekord!" bleiben.

### Migrations-Fix, Cookie-Menü, Rund um die Uhr (03.12.2026, Version 1.0.2)

- **Kritischer Fehler beim Update von älteren Versionen (Feldtest):** drift führt `onUpgrade` **ohne Transaktion** aus und setzt die Versionsnummer erst am Ende. `createTable` legt Tabellen mit der *heutigen* Definition an (IF NOT EXISTS), spätere `addColumn`-Schritte wollten dieselbe Spalte noch einmal → "duplicate column name: ref" (Update von Schema 8: Schritt 9 legte cookie_ledger mit ref an, Schritt 10 wollte ref hinzufügen). Danach scheiterte jeder Start schon an Schritt 9 (claimed_at gab es inzwischen). Folge beim Freund: DB öffnete nicht, App zeigte die Einrichtung (onboardingDone nicht lesbar), "Los geht’s" konnte nichts speichern. Seine Daten sind noch da (Version blieb 8), mit 1.0.2 drüber installieren.
- Fix: alle Spalten über `_addColumn` (prüft `PRAGMA table_info`), Index per `CREATE UNIQUE INDEX IF NOT EXISTS`. **Regel für künftige Migrationen: jeder Schritt muss wiederholbar sein.** Test `test/migration_test.dart`: heutige DB anlegen, per SQL auf Stand 8 / halb umgebaut / 10 / 1 zurückbauen (`DROP COLUMN`, `PRAGMA user_version`), neu öffnen, Daten + Spalten + zweiter Start prüfen. Ohne Fix scheitern 3 von 4 Tests mit "duplicate column".
- Fehler beim Öffnen sind jetzt sichtbar: `AppState.startupError` (resume → `_loadStartup` in try/catch) → Fehlerseite `_StartupError` in der Shell mit Fehlertext und "Erneut versuchen" (löscht nichts). "Los geht’s" zeigt einen Fehler per SnackBar statt still zu scheitern.
- **Cookie-Menü:** Antippen des Cookie-Zählers (Erfolge, mit kleinem Pfeil) öffnet `MenuAnchor` mit "Was sind Cookies?" (`showCookieInfo`: alle Verdienstwege mit Beträgen aus den Konstanten, "Zum Shop") und "Zum Shop" (bzw. "Shop ab Level 5").
- **Rund um die Uhr** (id `day_cycle`) ersetzt Nachteule und Frühaufsteher: eine Tageszeit pro Stufe, der Reihe nach (`dayCycleWindows`: Nachts 22–24 1 h, Abends 18–22 2 h, Nachmittags 14–18 2 h, Mittags 12–14 1 h, Früh 8–9 45 min, Legende ganz früh 1–3 1 h), jeweils an einem Tag. Allgemein: `AchievementDef.tierValue` (eigener Wert je Stufe) + `tierDescriptions`, `AchievementProgress.tierValues`/`valueAt`. Daten: `daily_stats.hourly_sec` (Schema 11, 24 Stundenwerte in Sekunden, `encodeHourly`/`decodeHourly` in aggregator.dart, ältere Tage werden aus den Sitzungen nachgetragen). Detail-Blatt zeigt je Stufe "bisher X".
- Abgeschaffte Erfolge: `deleteAchievementsExcept` löscht nur noch **offene** Stufen; abgeholte bleiben (unsichtbar) stehen, damit XP und Level nicht sinken.

### Feinschliff Übersicht und Einstellungen (03.12.2026, Version 1.0.3)

- Benachrichtigungen-Karte ohne Messenger-Hinweis; Datenvolumen: "Werte sind daher ungenau".
- Kategorien-Diagramm: `groupSmallCategories` (dashboard_screen.dart) zeigt höchstens 5 Kategorien mit mindestens 1 % einzeln, der Rest wird zu "Weitere (n)" (eine einzelne kleine bleibt einzeln). Prozente jetzt von der Gesamtzeit (vorher nur der 6 gezeigten).
- **Entwickler-Optionen** (versteckt, 7× auf "Version" in Einstellungen tippen, Meta `devMode`): "Hintergrund-Sammlung testen" (startet den stündlichen WorkManager-Job einmal sofort, nur zum Testen der Erfassung), "Rohdaten ansehen" und die Zeilen "Letzte (Hintergrund-)Sammlung". Für normale Nutzer ausgeblendet. Zum Debuggen bei Testern: Entwickler-Optionen einschalten lassen.

### Echte Limit-Sperre, Tagesaufgaben ohne Uhrzeit (04.12.2026, Version 1.0.4)

- **Tagesaufgaben** nur noch ohne Uhrzeit-Bindung: entfernt "15 min vor 9 Uhr" (morning), "45 min nach 20 Uhr" (evening), "15 min in der goldenen Stunde" (golden); neu "20× entsperren" (unlocks), "Eine App insgesamt 1 h" (favorite), "15 App-Sitzungen (je mind. 1 min)" (sessions). Test prüft, dass keine Uhrzeit-Aufgaben mehr im Pool sind.
- **Limit-Sperre** (Plugin, Kotlin): `BlockService` = Vordergrund-Dienst (`specialUse`, stille Benachrichtigung "Limit-Sperre aktiv", Kanal `block`), läuft nur wenn Sperre an + App-Limits vorhanden + `Settings.canDrawOverlays`. Bei eingeschaltetem Bildschirm jede Sekunde `queryEvents` (3 s Überlappung, Duplikate per Schlüssel raus), eigener Zähler pro App ab Mitternacht (ACTIVITY_RESUMED/PAUSED, SCREEN_NON_INTERACTIVE), alle 5 min und bei Tageswechsel neu ab Mitternacht. Nie gesperrt: GetAddicted, Startbildschirm(e), Einstellungen, Standard-Telefon, SystemUI. Gesamtlimit sperrt nicht (nur Hinweis).
- **Sperrbildschirm** `BlockOverlay`: Fenster TYPE_APPLICATION_OVERLAY (kein Activity-Start, der ist ab Android 15 aus dem Hintergrund verboten), bildschirmfüllend (`fitInsetsTypes = 0`), eigenes Zahlenfeld (nicht fokussierbar, keine Tastatur). Ablauf: "Limit erreicht" → "Zum Startbildschirm" oder "Mit PIN entsperren" → PIN → "Wirklich entsperren?" → "Ganz sicher?" (Knopf erst nach 3 s aktiv) → App bis Mitternacht frei.
- **BlockStore**: Einstellungen, Limits, Sperr-PIN (PBKDF2-HMAC-SHA256, Salz, 20.000 Runden) und heute entsperrte Apps als ein AES-GCM-verschlüsselter Eintrag (Keystore-Alias `tracking_block_key`) in SharedPreferences `app_block`. Nach 5 falschen PINs 60 s Pause. `BlockBootReceiver` (BOOT_COMPLETED, MY_PACKAGE_REPLACED) startet den Dienst neu.
- Plugin-Methoden `blockStatus`, `setBlockConfig`, `setBlockPin`, `verifyBlockPin`; `openGuided('overlay')` in MainActivity (ab Android 11 zeigt Android erst die Liste; nach dem Erteilen holt `FLAG_ACTIVITY_CLEAR_TOP` die App zurück, im Emulator geprüft).
- **App-Seite:** Schalter "Apps sperren, wenn das Limit erreicht ist" in Auswertung → Tageslimits (`setupBlocking`: Erklärung, Sperr-PIN zweimal, Overlay-Freigabe). Ausschalten, Limit erhöhen oder entfernen nur mit PIN (`AppState.limitChangeNeedsPin`; strenger machen und neue Limits ohne PIN). "PIN ändern" (alte PIN), "PIN vergessen?" (Displaysperre des Handys per local_auth, dann neue PIN). `AppState.block` (BlockStatus), `_refreshBlock(sync:)` bei jedem Öffnen und nach Limit-Änderungen. Limit-Benachrichtigung sagt bei aktiver Sperre "… ist gesperrt".
- Im Emulator end-to-end geprüft: Chrome/Messages mit 1-min-Limit → nach ~1 min Sperrbildschirm, falsche PIN abgewiesen, richtige PIN + 2 Bestätigungen → frei; "Zum Startbildschirm" → Sperre weg, erneut öffnen → sofort wieder gesperrt; Dienst startet nach Update neu.
- Fehler gefunden durch Widget-Test: PIN-Dialog räumte seinen TextEditingController zu früh auf (`whenComplete(dispose)` während der Ausblend-Animation) → eigenes StatefulWidget `_PinDialog`.

### Zufalls-PIN, Benachrichtigungen beim Öffnen weg (04.12.2026, Version 1.0.5)

- PIN-Dialog (`_PinDialog` in ui/block_pin.dart): Augen-Symbol zum Anzeigen/Verbergen; beim Festlegen "Zufällige PIN erzeugen" (`randomPin`, 6 Ziffern, `Random.secure`), bleibt verborgen, kein Wiederholen nötig (Rückgabe `(pin, generated)`).
- Zahl am App-Symbol (Samsung zählt die Benachrichtigungen der App in der Leiste): `MainActivity.onResume` entfernt beim Öffnen alle eigenen Benachrichtigungen außer dauerhaften (Limit-Sperre aktiv, deren Kanal hat ohnehin keinen Punkt). Im Emulator geprüft.

### Einrichtungsassistent, neuer Tag, Nachrichten (04.12.2026, Version 1.0.6)

- **Einrichtungsassistent zählte als Nutzung** (Feldtest Samsung, frisch aufgesetzt: "Samsung Einrichtungsassistent" 0–17 Uhr, "Erste Nutzung 00:00"): `isIgnoredPackage()` (session_builder.dart: Pakete mit "setupwizard", com.android.provision, com.android.managedprovisioning, com.google.android.apps.restore); der Aggregator wirft ihre Events vor der Engine raus. `engineVersion` 7 → alle Tage mit Rohdaten werden neu berechnet. Test in aggregator_test.
- **Neuer Tag beim Öffnen:** War man auf "heute", zeigt die App schon immer den neuen Tag (`_followsNow`). Neu: Auch wer vorher in einem alten Zeitraum war, landet nach einem Tageswechsel wieder bei "heute" (`_pausedDay`). Bleibt die App über Mitternacht offen, springt "heute" beim minütlichen Sammeln mit.
- **Nachrichten in den App-Details:** Bei Apps der Kategorie Kommunikation heißt die Kachel "Nachrichten (ca.)" (= gezählte Benachrichtigungen, kein Inhalt) und steht immer da; ohne Benachrichtigungszugriff "–" plus Knopf "Zugriff erlauben, um Nachrichten zu zählen" (`openGuided('media')`).

### Wiedergaben, Reaktionszeit, Scroll-Marathons (04.12.2026, Version 1.0.7)

- **Engine** (`summarize`, session_builder.dart): `AppUsageSummary.mediaPlays` (Mediensitzungen, die im Tag beginnen), `reactionTime`/`reactions` über `reactionsOf()` (pro Öffnen die Zeit seit der ersten unbeantworteten Benachrichtigung davor; Benachrichtigung bei offener App zählt nicht; über `maxReaction` = 60 min auch nicht).
- **Scroll-Marathons** (`scrollMarathons()` in usage/insights.dart): aktive Sitzungen in Scroll-Apps (`isScrollApp`: Kategorie Social + TikTok) ab `scrollMarathonMin` = 20 min am Stück, Lücken bis 30 s verbinden. Aggregator ermittelt sie mit `resolveCategory` pro Tag.
- **Schema 12:** `daily_app_stats.media_plays|reaction_ms|reactions|scroll_marathons`, `daily_stats.scroll_marathons|longest_scroll_ms|longest_scroll_pkg` (alle per `_addColumn`, Migrationstest "Update von Schema 11"). `engineVersion` 8 → Tage mit Rohdaten werden neu berechnet; ältere Tage haben 0.
- **Anzeige:** App-Details (Kacheln je nach App, paarweise): "Nachrichten (ca.)" + "Reaktionszeit Ø" (Kommunikation), "Medien abgespielt" + "Wiedergaben", "Scroll-Marathons" (Scroll-Apps). Auswertung: Karte "Scroll-Marathons" (7/14 Tage, längster der letzten 7 Tage mit App und Tag). Neuer Erfolg **Scroll-Marathon** (id `scroll`, 1/10/25/50/100/250). Reels/Shorts zählen geht nicht (bräuchte Bildschirm-Mitlesen per Bedienungshilfe, bewusst ausgeschlossen).
- Tests: `test/extras_test.dart` (Reaktionszeit, Scroll-Marathons, Aggregator speichert alles pro Tag).

### Höchstlevel 100 und Belohnungen bis 100 (04.12.2026, Version 1.0.8)

- **Level-Formel** (unverändert): Level n ab `50·n·(n−1)` XP, Schritt n→n+1 kostet 100·n XP (progressiv). XP: 1 pro Minute App-Zeit, 50 pro abgeholter Stufe, XP-Booster.
- **Höchstlevel** `maxLevel = 100` (495.000 XP, achievements.dart): `levelFor` hört bei 100 auf, gibt dann `needed = 0` zurück; XP zählen weiter. Anzeige "Level MAX" (Erfolge-Kopf), "MAX" im Abzeichen, voller Balken, "Höchstes Level erreicht"; Level-Feier "MAX LEVEL!"; Widget "Level MAX" mit vollem Balken. Level-Cookies gibt es höchstens bis 100.
- **Neue Spezialbelohnungen** (Special.level): L40 Titel "Veteran", L50 Thema "Galaxie" (immer dunkel, AMOLED, funkelnde Sterne `ui/starfield.dart` über `GlassBackground(stars:)`), L60 Rahmen "Diamant" (eisblau, animiert, Glanz), L75 Titel "Ikone" + Level-Feier-Effekt "Diamantregen" (`effect:diamonds`), L100 Titel "MAX" + Rahmen "Unendlich" (Gold → Regenbogen, gegenläufig animiert). Rahmen mit Glanz: `_shiny` (holo, diamond, max). Tests: Höchstlevel (achievements_test), Belohnungen 40–100 (rewards_test).

## Code-Struktur

- `packages/usage_collector/` – lokales Flutter-Plugin (Kotlin `UsageCollector.kt` + `UsageCollectorPlugin.kt`, `DatabaseKeyStore.kt`, `Notifier.kt`, `MediaListenerService.kt` + `MediaLog.kt`, Dart-Klasse `UsageCollector`, Modelle in `lib/src/models.dart`). Kanal: `com.codewithmax.usage_collector`.
- `lib/data/database.dart` – drift-DB `tracking`, Schema 4: `raw_events`, `apps` (+ `is_launcher`), `meta`, `sessions`, `daily_app_stats` (+ `media_ms`), `daily_stats`, `app_limits`, `network_usages`. Migration in `migration.onUpgrade`. `database.g.dart` ist generiert (`dart run build_runner build`) und wird mit committet.
- `lib/data/aggregator.dart` – berechnet Sitzungen + Tageswerte (nach jeder Sammlung).
- `lib/util/days.dart` – Tages-Hilfsfunktionen (Zeitumstellung!).
- `lib/data/harvester.dart` – holt neue Events (ab letzter Sammlung − 5 min Überlappung) und speichert sie.
- `lib/background/background_tasks.dart` – WorkManager-Setup und `callbackDispatcher`.
- `lib/usage/session_builder.dart` – Session-Engine (reines Dart).
- `lib/app_state.dart` – zentraler Zustand (Berechtigung, App-Sperre, Sammeln beim Öffnen, gewählter Zeitraum, geladene Daten, Auswertung, Limits, Icons).
- `lib/data/secure_db.dart` – verschlüsselte DB öffnen, Klartext-Migration.
- `lib/data/insights_repository.dart` – Daten für "Auswertung" + `checkLimits()`; reine Logik in `lib/usage/insights.dart`.
- `lib/security/app_lock.dart` – App-Sperre (local_auth) und `SystemChannel` zur MainActivity.
- `lib/ui/responsive.dart` – Breakpoints, `TwoColumns`, `bottomSpace()`.
- `lib/data/stats_repository.dart` – liest Tageswerte für einen Zeitraum (`PeriodData`).
- `lib/usage/period.dart` (Tag/Woche/Monat, KW) und `period_stats.dart` (Stundenwerte, Durchschnitt, Vergleich) – reines Dart.
- `lib/ui/` – Theme, Glas, Expressive-Formen, Feder-Auswahl, Navigationsleiste, Diagramme, App-Icons.
- `lib/screens/achievements_screen.dart` – Erfolge (Level, zuletzt freigeschaltet, Abzeichen-Raster, Stufen-Details).
- `lib/data/achievement_repository.dart` – Kennzahlen + `checkAchievements()`, `updateHomeWidget()`.
- `lib/data/pipeline.dart` (`afterHarvest`), `rewards.dart` (Cookies, Shop, Spezial), `quests.dart`, `recap.dart`; `lib/usage/shop.dart` (Katalog); UI: `ui/level_up.dart`, `ui/level_badge.dart`, `ui/quest_card.dart`, `ui/streak_card.dart`, `screens/shop_screen.dart`.
- `lib/screens/shell_screen.dart` (Grundgerüst + Navigation), `dashboard_screen.dart`, `apps_screen.dart`, `app_detail_screen.dart` (mit Tageslimit), `insights_screen.dart`, `lock_screen.dart`, `more_screen.dart` (Sicherheit).
- `lib/screens/diagnose_screen.dart` – alte Testoberfläche (Sitzungen / Events / Systemvergleich), erreichbar über "Mehr → Rohdaten ansehen".
- `lib/screens/onboarding_screen.dart` – geführte Einrichtung beim ersten Start; danach `lib/ui/coach_tour.dart` (Rundgang).
- Tests: `session_builder_test`, `harvester_test`, `aggregator_test`, `stats_repository_test` (In-Memory-SQLite), `days_test`, `period_test`, `period_stats_test`, `app_widget_test` (ganze App hochkant + quer, `FakeCollector`/`FakeSystem` aus `test/fakes.dart`), `insights_test`, `secure_db_test` (echte Verschlüsselung mit sqlite3mc auf dem PC).
- Screenshots für README: `docs/screenshots/`.
- Debug: Die DB auf dem Gerät ist verschlüsselt; `run-as ... cat` zeigt nur noch, *dass* sie verschlüsselt ist (Kopf ≠ "SQLite format 3").

## Technische Hinweise

- Flutter 3.50: Material-Widgets kommen aus `package:material_ui/material_ui.dart`, **nicht** mehr aus `package:flutter/material.dart` (deprecated).
- Android SDK liegt unter `C:\Android\Sdk` (adb: `C:\Android\Sdk\platform-tools\adb.exe`, ggf. nicht im PATH). AVD: `Pixel_8_Pro`. Fenster ist auf den Bildschirm des Nutzers (1280×752) verkleinert: `window.scale` in `~/.android/avd/Pixel_8_Pro.avd/emulator-user.ini`, `showDeviceFrame=no` in `config.ini`. Emulator sauber beenden mit `adb shell reboot -p`.
- Emulator-Speicher kann volllaufen (INSTALL_FAILED_INSUFFICIENT_STORAGE) → `adb shell pm trim-caches 4G`.
- Build-Warnung zu Kotlin Gradle Plugin bei `workmanager_android` ist bekannt und harmlos (Plugin-Seite).
- Gradle-Build aus Claudes Shell braucht `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:\Android` (sonst "Unable to establish loopback connection"); betrifft nur Claudes Umgebung.

## Hinweise für die Arbeit

- Nutzer ist kein Profi-Entwickler: Schritte erklären, einfache Lösungen bevorzugen.
- Session-Engine in reinem Dart halten und mit Unit-Tests abdecken (Mitternacht, Zeitumstellung, fehlende PAUSED-Events).
