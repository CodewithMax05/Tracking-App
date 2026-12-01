# CLAUDE.md – Tracking-App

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
- Libraries: drift + drift_flutter (SQLite), workmanager; geplant: fl_chart, Riverpod.
- Package-ID: `com.codewithmax.tracking_app`

## Android-Datenquellen

- `UsageStatsManager.queryEvents()` – ACTIVITY_RESUMED/PAUSED, SCREEN_INTERACTIVE/NON_INTERACTIVE, KEYGUARD_HIDDEN, FOREGROUND_SERVICE_START/STOP (API 29+)
- `NotificationListenerService` + `MediaSessionManager` – Medienwiedergabe im Hintergrund
- `NetworkStatsManager` – Datenvolumen pro App, Vordergrund/Hintergrund
- Rohdaten hält Android nur wenige Tage → regelmäßig per WorkManager einsammeln und lokal speichern.
- Kein AccessibilityService (Play-Store-Risiko).

## Testen

- Android-Emulator (mit Google-Play-Image) für die Entwicklung.
- Berechtigung per adb: `adb shell appops set com.codewithmax.tracking_app GET_USAGE_STATS allow`
- Echtes Handy als Referenz vor jedem Meilenstein-Abschluss (Hersteller-Akkuoptimierung gibt es nur dort).

## Meilensteine

M0 Machbarkeitstest → M1 Erfassung → M2 Session-Engine → M3 Dashboard → M4 Auswertungen → M5 Hintergrund erweitert → M6 Release → (M7 iOS, M8 Sync-Backend optional)

Aktueller Stand (01.12.2026): **M0, M1 und M2 erledigt.** Nächster Schritt: M3 (Dashboard mit Diagrammen: Tag/Woche/Monat, Top-Apps, Kategorien, Tages-Zeitstrahl).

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

## Code-Struktur

- `packages/usage_collector/` – lokales Flutter-Plugin (Kotlin `UsageCollector.kt` + `UsageCollectorPlugin.kt`, Dart-Klasse `UsageCollector`, Modelle in `lib/src/models.dart`). Kanal: `com.codewithmax.usage_collector`.
- `lib/data/database.dart` – drift-DB `tracking`, Schema 2: `raw_events`, `apps` (+ `is_launcher`), `meta`, `sessions`, `daily_app_stats`, `daily_stats`. Migration in `migration.onUpgrade`. `database.g.dart` ist generiert (`dart run build_runner build`) und wird mit committet.
- `lib/data/aggregator.dart` – berechnet Sitzungen + Tageswerte (nach jeder Sammlung).
- `lib/util/days.dart` – Tages-Hilfsfunktionen (Zeitumstellung!).
- `lib/data/harvester.dart` – holt neue Events (ab letzter Sammlung − 5 min Überlappung) und speichert sie.
- `lib/background/background_tasks.dart` – WorkManager-Setup und `callbackDispatcher`.
- `lib/usage/session_builder.dart` – Session-Engine (reines Dart).
- `lib/screens/home_screen.dart` – Testoberfläche (Übersicht / Sitzungen / Events), liest vorberechnete Werte aus der DB.
- `lib/screens/permission_screen.dart` – Onboarding für den Nutzungszugriff.
- Tests: `session_builder_test`, `harvester_test`, `aggregator_test` (In-Memory-SQLite), `days_test`.
- Debug: DB vom Emulator holen mit `adb exec-out run-as com.codewithmax.tracking_app cat app_flutter/tracking.sqlite` (und `-wal`).

## Technische Hinweise

- Flutter 3.50: Material-Widgets kommen aus `package:material_ui/material_ui.dart`, **nicht** mehr aus `package:flutter/material.dart` (deprecated).
- Android SDK liegt unter `C:\Android\Sdk` (adb: `C:\Android\Sdk\platform-tools\adb.exe`, ggf. nicht im PATH). AVD: `Pixel_8_Pro`.
- Emulator-Speicher kann volllaufen (INSTALL_FAILED_INSUFFICIENT_STORAGE) → `adb shell pm trim-caches 4G`.
- Build-Warnung zu Kotlin Gradle Plugin bei `workmanager_android` ist bekannt und harmlos (Plugin-Seite).
- Gradle-Build aus Claudes Shell braucht `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:\Android` (sonst "Unable to establish loopback connection"); betrifft nur Claudes Umgebung.

## Hinweise für die Arbeit

- Nutzer ist kein Profi-Entwickler: Schritte erklären, einfache Lösungen bevorzugen.
- Session-Engine in reinem Dart halten und mit Unit-Tests abdecken (Mitternacht, Zeitumstellung, fehlende PAUSED-Events).
