# Tracking-App

Flutter-App, die erfasst, wie viel Zeit man in welcher App verbringt, und das grafisch auswertet. Unterscheidet zwischen aktiver Nutzung und Hintergrund-Nutzung (Musik, Navigation usw.). Alle Daten bleiben lokal auf dem Gerät.

**Status:** M3 (Dashboard mit Diagrammen) abgeschlossen

| Tag | Woche | App-Details | Dunkel |
|---|---|---|---|
| ![Tag](docs/screenshots/m3_tag.png) | ![Woche](docs/screenshots/m3_woche.png) | ![App-Details](docs/screenshots/m3_app_details.png) | ![Dunkel](docs/screenshots/m3_dunkel.png) |

## Doku

- [Konzept (Markdown)](docs/KONZEPT.md)
- [Konzept (PDF)](docs/Konzept_Tracking-App.pdf)

## Tech-Stack

- Flutter (Dart) für UI und Auswertung
- Kotlin für die Datenerfassung auf Android (UsageStatsManager)
- drift (SQLite), WorkManager (stündliche Sammlung im Hintergrund)
- fl_chart für Diagramme, Design angelehnt an Material 3 Expressive mit Glas-Effekt
- Lokales Plugin `packages/usage_collector` für den Kotlin-Teil

## Starten

```powershell
flutter pub get
flutter run
```

Im Emulator die Berechtigung "Nutzungszugriff" per adb freigeben (App muss vorher installiert sein; adb liegt unter `C:\Android\Sdk\platform-tools`):

```powershell
adb shell appops set com.codewithmax.tracking_app GET_USAGE_STATS allow
```
