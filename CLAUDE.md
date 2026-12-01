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

Aktueller Stand: Projekt angelegt (`flutter create`), noch kein eigener Code. Nächster Schritt: M0.

## Hinweise für die Arbeit

- Nutzer ist kein Profi-Entwickler: Schritte erklären, einfache Lösungen bevorzugen.
- Session-Engine in reinem Dart halten und mit Unit-Tests abdecken (Mitternacht, Zeitumstellung, fehlende PAUSED-Events).
