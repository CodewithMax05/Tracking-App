# Tracking-App

Flutter-App, die erfasst, wie viel Zeit man in welcher App verbringt, und das grafisch auswertet. Unterscheidet zwischen aktiver Nutzung und Hintergrund-Nutzung (Musik, Navigation usw.). Alle Daten bleiben lokal auf dem Gerät.

**Status:** Konzeptphase / Projekt angelegt

## Doku

- [Konzept (Markdown)](docs/KONZEPT.md)
- [Konzept (PDF)](docs/Konzept_Tracking-App.pdf)

## Tech-Stack

- Flutter (Dart) für UI und Auswertung
- Kotlin für die Datenerfassung auf Android (UsageStatsManager)
- drift (SQLite), fl_chart

## Starten

```powershell
flutter pub get
flutter run
```

Im Emulator die Berechtigung "Nutzungszugriff" per adb freigeben:

```powershell
adb shell appops set com.codewithmax.tracking_app GET_USAGE_STATS allow
```
