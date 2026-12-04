# Play Store – Texte und Formular-Antworten

## Store-Eintrag

**Name:** GetAddicted

**Kurzbeschreibung** (max. 80 Zeichen):
> Deine Bildschirmzeit als Spiel: Statistiken, Level, Erfolge und Jahresrückblick.

**Beschreibung:**

> Wie viel Zeit verbringst du wirklich am Handy, und in welchen Apps? GetAddicted macht deine Bildschirmzeit sichtbar und belohnt sie: mit Level, Erfolgen und einem Jahresrückblick wie bei deinem Lieblings-Musikdienst.
>
> STATISTIKEN
> • App-Zeit pro Tag, Woche, Monat und Jahr mit wischbarer Zeitleiste
> • Kumulierter Tagesverlauf im Vergleich zu deinem Durchschnitt
> • Zeitstrahl, Tagesfakten, meistgenutzte Apps und Kategorien
> • Aktiv oder im Hintergrund: Musik, Navigation und Downloads getrennt
> • Benachrichtigungen pro App, Datenvolumen (WLAN/Mobil)
>
> AUSWERTUNG
> • Vorwochenvergleich, Trend über 8 Wochen, Nachtnutzung, Entsperrungen
> • Tageslimits pro App oder für alle Apps zusammen, mit Hinweis; auf Wunsch werden Apps nach dem Limit gesperrt (Entsperren nur mit PIN)
>
> ERFOLGE
> • Level und Erfahrungspunkte für deine Nutzung
> • Über 25 Erfolge mit je 5 Stufen: Power-Tag, Marathon, Nachteule, Gamer, Serienjunkie …
> • Jahresrückblick ab dem 30. Dezember: Top-Apps, Rekordtag, dein Nutzungstyp
>
> PRIVAT UND SICHER
> • Alle Daten bleiben auf deinem Gerät, verschlüsselt
> • Keine Internet-Berechtigung, kein Konto, keine Werbung
> • Optionale App-Sperre mit Fingerabdruck
>
> Dazu: Homescreen-Widget, Hoch- und Querformat, helles und dunkles Design im Stil von Material 3 Expressive.

**Kategorie:** Tools (Alternative: Lifestyle)
**Inhaltsfreigabe:** Fragebogen ausfüllen; keine Gewalt, keine Nutzerinteraktion, keine Standortfreigabe.

## Datensicherheit (Data Safety)

| Frage | Antwort |
|---|---|
| Erhebt oder teilt die App Nutzerdaten? | **Nein.** Daten werden nur auf dem Gerät verarbeitet und nie übertragen. (Google zählt reine Verarbeitung auf dem Gerät nicht als „Erhebung“.) |
| Werden Daten verschlüsselt übertragen? | Entfällt (keine Übertragung) |
| Können Nutzer das Löschen ihrer Daten anfordern? | Ja, über „Daten löschen“ in den Android-Einstellungen oder Deinstallation |

## Berechtigungs-Erklärungen

**QUERY_ALL_PACKAGES** (Kategorie „App-Nutzung / Geräteverwaltung“):
> GetAddicted ist eine App zur Auswertung der eigenen Bildschirmzeit. Um die Nutzungszeiten verständlich darzustellen, muss die App Namen, Symbole und Kategorien aller vom Nutzer verwendeten Apps anzeigen. Die Liste wird ausschließlich auf dem Gerät verwendet und nicht übertragen.

**PACKAGE_USAGE_STATS** (Nutzungszugriff, vom Nutzer in den Einstellungen erteilt):
> Kernfunktion der App: Auswertung, welche Apps wie lange genutzt werden. Ohne diese Berechtigung kann die App nicht funktionieren. Die Daten bleiben verschlüsselt auf dem Gerät.

**Benachrichtigungszugriff (NotificationListenerService), optional:**
> Wird nur genutzt, um zu erkennen, wann eine App Medien abspielt (Mediensitzungen) und um Benachrichtigungen pro App zu zählen, ähnlich wie Digital Wellbeing. Inhalte, Titel oder Absender werden weder gelesen noch gespeichert. Die Funktion ist optional und kann jederzeit deaktiviert werden.

**SYSTEM_ALERT_WINDOW** („Über anderen Apps einblenden“), optional:
> Nur für die vom Nutzer eingeschaltete Limit-Sperre: Ist das selbst gesetzte Tageslimit einer App erreicht, legt GetAddicted einen Sperrbildschirm über diese App. Entsperren ist mit einer vom Nutzer gewählten PIN möglich.

**FOREGROUND_SERVICE_SPECIAL_USE** (Vordergrund-Dienst „specialUse“):
> Der Dienst läuft nur, wenn der Nutzer die Limit-Sperre eingeschaltet und Limits gesetzt hat. Er prüft bei eingeschaltetem Bildschirm, ob eine App mit erreichtem Tageslimit geöffnet wird, und zeigt dann den Sperrbildschirm. Ohne dauerhaft laufenden Dienst könnte die Sperre nicht rechtzeitig greifen. Es gibt keine passende andere Dienst-Art.

**RECEIVE_BOOT_COMPLETED:** startet nur die Limit-Sperre nach einem Neustart wieder (falls eingeschaltet), außerdem WorkManager (stündliche Datensammlung).

## Grafiken

- App-Icon 512×512: aus `android/app/src/main/res/drawable/ic_launcher_*.xml` exportieren (Android Studio → Image Asset oder Screenshot des Icons)
- Feature-Grafik 1024×500: Verlauf #2F5D8A → #6A4FB0, Name „GetAddicted“, Keks-Symbol
- Screenshots: `docs/screenshots/` (Tag, Woche, Erfolge, Jahresrückblick, Widget)
