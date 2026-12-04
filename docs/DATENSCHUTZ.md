# Datenschutzerklärung – GetAddicted

Stand: 2. Dezember 2026

GetAddicted zeigt dir, wie du dein Handy nutzt. Dafür liest die App Nutzungsdaten auf deinem Gerät aus. **Alle Daten bleiben auf deinem Gerät.** Die App hat keinen Server, kein Benutzerkonto und keine Internet-Berechtigung. Sie kann technisch nichts senden.

## Welche Daten die App verarbeitet

| Daten | Wofür | Woher |
|---|---|---|
| Welche App wann im Vordergrund war, Bildschirm an/aus, Entsperrungen | Nutzungszeiten, Diagramme, Erfolge | Android „Nutzungszugriff“ (UsageStatsManager) |
| Name, Symbol und Kategorie installierter Apps | Anzeige in der App | Android (Paketliste) |
| Datenvolumen pro App (WLAN/Mobil) | Karte „Datenvolumen“ | Android-Netzwerkstatistik |
| Wann eine App Medien abspielt, wann eine App eine Benachrichtigung schickt (nur App und Zeitpunkt) | Medienzeit, Benachrichtigungen pro App | Nur wenn du den „Benachrichtigungszugriff“ erlaubst |
| Deine Einstellungen (Tageslimits, eigene Kategorien, App-Sperre) | Funktion der App | Deine Eingaben |

**Nicht gespeichert** werden Inhalte: keine Texte, Titel oder Absender von Benachrichtigungen, keine Liedtitel, keine Webseiten, keine Nachrichten.

## Speicherung und Schutz

- Die Daten liegen in einer **verschlüsselten Datenbank** (ChaCha20-Poly1305) im privaten Speicher der App. Der Schlüssel ist durch den Android-Keystore (Sicherheits-Hardware des Geräts) geschützt.
- **Rohdaten** (einzelne Ereignisse) werden nach **90 Tagen gelöscht**. Berechnete Statistiken (Tageswerte, Sitzungen, Erfolge) bleiben, bis du die App deinstallierst oder ihre Daten löschst.
- Die Daten werden **nicht gesichert** (kein Google-Backup) und beim Gerätewechsel **nicht übertragen**.
- Das **Homescreen-Widget** speichert nur, was es anzeigt (App-Zeit heute, Level, meistgenutzte App), unverschlüsselt im privaten Speicher der App, weil es sichtbar auf dem Startbildschirm steht.
- Optional schützt die **App-Sperre** (Fingerabdruck, Gesicht oder PIN) den Zugriff und blendet Inhalte in der App-Übersicht aus.

## Weitergabe

Es werden keine Daten an Dritte oder an den Entwickler übertragen. Es gibt keine Werbung, keine Analyse-Dienste und keine Absturzberichte über das Internet.

## Berechtigungen

| Berechtigung | Grund |
|---|---|
| Nutzungszugriff (`PACKAGE_USAGE_STATS`) | Kernfunktion: Nutzungszeiten pro App |
| Alle Apps sehen (`QUERY_ALL_PACKAGES`) | Namen, Symbole und Kategorien der genutzten Apps anzeigen |
| Benachrichtigungszugriff (optional) | Medienwiedergabe erkennen und Benachrichtigungen pro App zählen |
| Benachrichtigungen senden | Hinweis bei erreichtem Tageslimit und bei neuen Erfolgen |
| Biometrie | Optionale App-Sperre |
| Über anderen Apps einblenden (optional) | Limit-Sperre: Sperrbildschirm über Apps, deren Tageslimit erreicht ist |
| Vordergrund-Dienst, Start nach Neustart (nur mit Limit-Sperre) | Die Sperre bleibt aktiv, auch wenn GetAddicted geschlossen ist; stille Benachrichtigung „Limit-Sperre aktiv“ |

Die Sperr-PIN der Limit-Sperre wird nur als gesalzener Hash gespeichert, zusammen mit den Limits verschlüsselt (Schlüssel im Android-Keystore).

Alle Berechtigungen lassen sich jederzeit in den Android-Einstellungen entziehen.

## Deine Rechte

Du hast die volle Kontrolle: Über *Android-Einstellungen → Apps → GetAddicted → Speicher → Daten löschen* entfernst du alle Daten sofort. Beim Deinstallieren werden ebenfalls alle Daten gelöscht.

## Kontakt

Fragen zum Datenschutz: *[E-Mail-Adresse vor Veröffentlichung eintragen]*
