# GetAddicted

(Paketname `com.getaddicted.app`; Projektordner und Dart-Paket heißen intern weiter `tracking_app`.)

Flutter-App, die belohnt und erfasst, wie viel Zeit man in welcher App verbringt, und das grafisch auswertet. Unterscheidet zwischen aktiver Nutzung und Hintergrund-Nutzung (Musik, Navigation usw.). Alle Daten bleiben lokal auf dem Gerät.

**Status:** M5 abgeschlossen, dazu Jahresrückblick, Erfolge mit Level, Benachrichtigungen pro App, Tagesfakten, Limits, verschlüsselte Datenbank, Quermodus

| Tag | Woche | App-Details | Dunkel |
|---|---|---|---|
| ![Tag](docs/screenshots/m3_tag.png) | ![Woche](docs/screenshots/m3_woche.png) | ![App-Details](docs/screenshots/m3_app_details.png) | ![Dunkel](docs/screenshots/m3_dunkel.png) |

| Auswertung | Erfolge | Tagesfakten | Sicherheit |
|---|---|---|---|
| ![Auswertung](docs/screenshots/m4_auswertung.png) | ![Erfolge](docs/screenshots/erfolge.png) | ![Tagesfakten](docs/screenshots/tagesfakten.png) | ![Sicherheit](docs/screenshots/m4_sicherheit.png) |

| Zeitleiste | Jahresrückblick | Zusammenfassung |
|---|---|---|
| ![Zeitleiste](docs/screenshots/zeitleiste.png) | ![Rückblick](docs/screenshots/rueckblick_nr1.png) | ![Ende](docs/screenshots/rueckblick_ende.png) |

| Widget | Willkommen |
|---|---|
| ![Widget](docs/screenshots/widget.png) | ![Onboarding](docs/screenshots/onboarding.png) |

![Quermodus](docs/screenshots/m4_quermodus.png)

## Datenschutz und Sicherheit

- Datenbank verschlüsselt (SQLite3MultipleCiphers, ChaCha20-Poly1305), Schlüssel geschützt im Android-Keystore
- Keine Internet-Berechtigung, kein Cloud-Backup, keine Übertragung auf neue Geräte
- Optionale App-Sperre mit Fingerabdruck, Gesicht oder PIN, Sperrzeit wählbar (blendet die App auch in der App-Übersicht aus)
- Medien und Benachrichtigungen: gespeichert wird nur App und Zeitpunkt, nie Inhalte

## Doku

- [Release-Anleitung](docs/RELEASE.md), [Play-Store-Texte](docs/PLAY_STORE.md), [Datenschutz](docs/DATENSCHUTZ.md)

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
adb shell appops set com.getaddicted.app GET_USAGE_STATS allow
```
