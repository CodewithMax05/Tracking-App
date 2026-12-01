# Tracking-App – Konzept

Stand: 01.12.2026

## 1. Ziel

Eine Handy-App, die erfasst, wie viel Zeit man in welcher App verbringt, und das als Statistik grafisch darstellt und auswertet. Dabei wird unterschieden zwischen **aktiver Nutzung** (App im Vordergrund, Bildschirm an) und **Hintergrund-Nutzung** (z. B. Musik, Navigation, Aufnahme).

Die Daten bleiben lokal auf dem Gerät. Ein Server ist für die Kernfunktion nicht nötig.

## 2. Machbarkeit

- **PWA / Web-App (z. B. Python + Flask):** nicht möglich. Der Browser ist eine Sandbox und sieht keine anderen Apps.
- **Sensoren (Beschleunigung, Licht, Nähe):** liefern keine Information darüber, welche App läuft. Höchstens als Kontext-Zusatz nutzbar.
- **Datenquelle ist das Betriebssystem.** Android und iOS unterscheiden sich hier stark.

| Thema | Android | iOS |
|---|---|---|
| Schnittstelle | UsageStatsManager (Berechtigung "Nutzungszugriff") | Screen Time API (FamilyControls, DeviceActivity) |
| Rohdaten pro App | Ja, mit Zeitstempeln für jedes Öffnen/Schließen | Nein, Daten nur in abgeschotteter Report-Erweiterung anzeigbar |
| App-Namen | Ja | Nur verschlüsselte Tokens, Anzeige durch das System |
| Aktiv vs. Hintergrund | Größtenteils möglich | Nicht möglich |
| Freigabe | Begründung im Play Store | Entitlement muss von Apple genehmigt werden |

**Fazit:** Android ist der Kern und voll umsetzbar. iOS ist nur stark eingeschränkt möglich und ein optionaler Bonus.

## 3. Was auf Android messbar ist

| Was | Quelle | Qualität |
|---|---|---|
| Aktive Nutzung | UsageEvents ACTIVITY_RESUMED / ACTIVITY_PAUSED + SCREEN_INTERACTIVE | Sehr gut |
| Entsperrungen, erste App nach Entsperren | KEYGUARD_HIDDEN | Gut |
| Hintergrund mit Dienst (Musik, Navi, Aufnahme) | FOREGROUND_SERVICE_START / _STOP (ab Android 10) | Gut |
| Medienwiedergabe im Hintergrund | MediaSessionManager über NotificationListenerService | Gut (zweite Berechtigung) |
| Datenvolumen Vordergrund/Hintergrund pro App | NetworkStatsManager | Gut (Zusatzkennzahl) |
| App-Kategorie | ApplicationInfo.category (ab Android 8) | Mittel (nicht jede App pflegt sie) |
| Reiner Hintergrund ohne Dienst (z. B. Sync) | – | Nicht messbar, nur Datenvolumen |
| Akkuverbrauch pro App | – | Nur für System-Apps zugänglich |
| Bildschirm an, aber keine Berührung | Nur per AccessibilityService | Bewusst weggelassen (Play-Store-Risiko) |

## 4. Tech-Stack

- **Flutter (Dart)** für UI, Auswertung und Diagramme
- **Kotlin** im Android-Teil für die Datenerfassung, angebunden über Platform Channels (MethodChannel)
- **WorkManager** (Android) für regelmäßiges Einsammeln der Events, z. B. stündlich. Android hält Rohdaten nur wenige Tage vor, deshalb sichert die App sie selbst.
- **drift** (SQLite) als lokale Datenbank
- **fl_chart** für Diagramme
- **State-Management:** Riverpod (Vorschlag)
- **Optional iOS:** native Swift-Erweiterung (DeviceActivityReport), eingebettet in die Flutter-App
- **Optional Backend:** Python (FastAPI oder Flask) für Backup/Sync und Web-Dashboard

## 5. Architektur

| Schicht | Aufgabe |
|---|---|
| Kotlin: UsageCollector | Liest UsageEvents, Foreground-Service-Events, Netzwerkstatistik aus |
| Kotlin: MediaListener | NotificationListenerService, erkennt aktive Medienwiedergabe |
| Platform Channel | Übergibt Rohdaten an Dart |
| Dart: Session-Engine | Baut aus Rohdaten Sitzungen (aktiv / Hintergrund / Medien) |
| Dart: Datenbank (drift) | Speichert Rohdaten, Sitzungen und Tagessummen |
| Dart: UI | Dashboard, Detailansichten, Auswertungen, Einstellungen |

### Datenmodell (grob)

- **apps:** Paketname, Anzeigename, Kategorie, Icon
- **raw_events:** Paketname, Event-Typ, Zeitstempel (zum Nachrechnen)
- **sessions:** Paketname, Start, Ende, Typ (aktiv, hintergrund, medien)
- **daily_stats:** Datum, Paketname, aktive Zeit, Hintergrundzeit, Öffnungen, Datenvolumen

## 6. Funktionen

- Tages-, Wochen- und Monatsübersicht
- Top-Apps nach aktiver und nach Hintergrundzeit
- Auswertung nach Kategorien (Social, Spiele, Video, ...)
- Zeitstrahl über den Tag (wann wurde welche App genutzt)
- Entsperrungen pro Tag, erste App nach dem Entsperren
- Nachtnutzung, Trends, Vergleich mit Vorwoche
- Limits pro App mit Benachrichtigung
- Export der eigenen Daten (CSV/JSON)

## 7. Testen: Emulator vs. echtes Gerät

**Android-Emulator funktioniert** für die Entwicklung:

- UsageStatsManager liefert auch im Emulator echte Events, sobald man dort Apps öffnet.
- Die Berechtigung lässt sich per adb setzen, statt sie jedes Mal in den Einstellungen anzuklicken: `adb shell appops set com.codewithmax.tracking_app GET_USAGE_STATS allow`
- Für realistische Apps (Spotify, YouTube, ...) ein Emulator-Image **mit Google Play** verwenden.
- Mehrere Emulatoren mit verschiedenen Android-Versionen (z. B. 10, 13, 15) decken API-Unterschiede ab.

**Grenzen des Emulators:**

- Keine echten Nutzungsmuster über Tage, wenig installierte Apps
- Keine herstellerspezifischen Akku-Optimierungen (Xiaomi, Samsung, Huawei beenden Hintergrund-Apps)
- Bildschirm an/aus und Sperren verhalten sich teilweise anders

**Empfehlung:** Entwickeln im Emulator, regelmäßig und vor jedem Meilenstein-Abschluss auf dem echten Handy prüfen (USB-Debugging aktivieren). Das echte Handy ist die eigentliche Referenz.

**iOS:** Screen Time API funktioniert nicht im Simulator, nur auf echten Geräten. Außerdem braucht man für iOS-Builds einen Mac mit Xcode.

## 8. Herausforderungen

1. **Unsaubere Events:** fehlende PAUSED-Events, Split-Screen, Bild-im-Bild, Unterschiede zwischen Android-Versionen. Die Session-Engine ist der eigentliche Kern.
2. **Hersteller-Akkuoptimierung:** Hintergrundprozesse werden beendet. Lösung: Daten rückwirkend einsammeln statt live tracken.
3. **Zeit-Grenzfälle:** Sitzungen über Mitternacht, Zeitumstellung, Zeitzonen.
4. **Play-Store-Richtlinien:** Nutzungszugriff, QUERY_ALL_PACKAGES und NotificationListener müssen begründet werden, Datenschutzerklärung nötig.
5. **Onboarding:** Nutzer muss Berechtigungen manuell in den Einstellungen freigeben.
6. **iOS:** stark eingeschränkt, Entitlement nötig, Mac nötig.
7. **Abgrenzung zu Digital Wellbeing:** Mehrwert liegt in Aktiv/Hintergrund-Trennung und tieferen Auswertungen.

## 9. Meilensteine

| # | Meilenstein | Inhalt | Aufwand |
|---|---|---|---|
| M0 | Machbarkeitstest | Kotlin liest UsageEvents eines Tages aus, Ausgabe in Flutter. Test im Emulator und auf echtem Handy. | 1 Woche |
| M1 | Erfassung | Platform Channel, WorkManager, Rohdaten in drift, Berechtigungs-Onboarding | 1–2 Wochen |
| M2 | Session-Engine | Events werden zu Sitzungen (aktiv/Hintergrund), Unit-Tests für Grenzfälle | 2 Wochen |
| M3 | Dashboard | Tag/Woche/Monat, Top-Apps, Kategorien, Tages-Zeitstrahl | 2 Wochen |
| M4 | Auswertungen | Entsperrungen, Nachtnutzung, Trends, Vorwochenvergleich, Limits | 2 Wochen |
| M5 | Hintergrund erweitert | Medienerkennung, Datenvolumen Vordergrund/Hintergrund | 1–2 Wochen |
| M6 | Release | Feinschliff, Datenschutz, Play-Store-Formulare, Beta-Test | 1–2 Wochen |
| M7 | Optional: iOS | Screen-Time-Erweiterung, Entitlement bei Apple | 2–4 Wochen + Wartezeit |
| M8 | Optional: Sync | Python-Backend für Backup und Web-Dashboard | 2–3 Wochen |

## 10. Einschätzung

- **Android mit Aktiv/Hintergrund-Trennung:** mittlerer Schwierigkeitsgrad, realistisch 2–3 Monate nebenher.
- **iOS in gleichem Umfang:** nicht möglich, da Apple die Daten nicht freigibt.
- **Nächster Schritt:** M0 – Machbarkeitstest.
