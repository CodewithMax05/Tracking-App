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
- Geplante Libraries: drift (SQLite), fl_chart, Riverpod, WorkManager (Android).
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

Aktueller Stand (01.12.2026): **M0 erledigt.** Nächster Schritt: M1 (Erfassung + drift + WorkManager).

### Ergebnisse M0

- UsageEvents funktionieren im Emulator (Pixel 8 Pro, API 36). Unsere Aktiv-Zeiten stimmen sekundengenau mit den Tageswerten des Systems überein.
- Foreground-Service-Events (Start/Stop) kommen an und lassen sich als Hintergrundzeit auswerten.
- Falle: `queryAndAggregateUsageStats()` mischt Wochen-/Monats-Buckets ein → falsche Vergleichswerte. Für Vergleiche nur `queryUsageStats(INTERVAL_DAILY)` mit Buckets innerhalb des Zeitraums nutzen.
- Emulator läuft in UTC (GMT), nicht in deutscher Zeit – beim Vergleichen von Uhrzeiten beachten.
- Noch nicht auf echtem Handy getestet.

## Code-Struktur

- `android/.../UsageCollector.kt` – liest Events, Tages-Statistik, App-Namen
- `android/.../MainActivity.kt` – MethodChannel `com.codewithmax.tracking_app/usage` (Abfragen laufen im Hintergrund-Thread)
- `lib/usage/usage_models.dart` – Event-Typen und Modelle
- `lib/usage/usage_channel.dart` – Dart-Seite des Channels
- `lib/usage/session_builder.dart` – Session-Engine (reines Dart, getestet in `test/session_builder_test.dart`)
- `lib/screens/home_screen.dart` – M0-Testoberfläche (Übersicht / Sitzungen / Events)

## Technische Hinweise

- Flutter 3.50: Material-Widgets kommen aus `package:material_ui/material_ui.dart`, **nicht** mehr aus `package:flutter/material.dart` (deprecated).
- Android SDK liegt unter `C:\Android\Sdk` (adb: `C:\Android\Sdk\platform-tools\adb.exe`, ggf. nicht im PATH). AVD: `Pixel_8_Pro`.
- Gradle-Build aus Claudes Shell braucht `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:\Android` (sonst "Unable to establish loopback connection"); betrifft nur Claudes Umgebung.

## Hinweise für die Arbeit

- Nutzer ist kein Profi-Entwickler: Schritte erklären, einfache Lösungen bevorzugen.
- Session-Engine in reinem Dart halten und mit Unit-Tests abdecken (Mitternacht, Zeitumstellung, fehlende PAUSED-Events).
