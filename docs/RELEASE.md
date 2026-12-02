# Release (M6) – Schritt für Schritt

## 0. Test durch Freunde (ohne Play Store)

1. APK bauen: `flutter build apk --release --split-per-abi`, dann
   `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` verschicken (passt für fast alle Handys ab ca. 2017).
2. Auf dem Handy der Testperson: Datei öffnen → Android fragt „Aus dieser Quelle installieren?“ → erlauben → Installieren. Google Play Protect warnt evtl. („unbekannte App“) → „Trotzdem installieren“.
3. Voraussetzung: Android 10 oder neuer.
4. Updates: neue APK mit **gleichem Schlüssel** und höherer Versionsnummer installiert sich drüber, die Daten bleiben. Mit dem Debug-Schlüssel gebaute Test-APKs lassen sich später **nicht** durch die Play-Store-Version ersetzen (vorher deinstallieren).
5. Daten bleiben auf dem Handy der Testperson; zum Auswerten Screenshots schicken lassen.
6. Deinstallieren: App-Symbol lange drücken → „Deinstallieren“ (oder Einstellungen → Apps → GetAddicted → Deinstallieren). Dabei werden alle Daten der App gelöscht; der erteilte Nutzungszugriff verschwindet mit. Das Widget verschwindet ebenfalls.

## 1. Entscheidungen vor der ersten Veröffentlichung

- **Paketname**: festgelegt auf `com.getaddicted.app` (`applicationId` in `android/app/build.gradle.kts`). Nach der ersten Veröffentlichung im Play Store **nicht mehr änderbar**.
- **Version**: `version: 1.0.0+1` in `pubspec.yaml`. Vor jedem Update die Zahl nach dem `+` erhöhen (z. B. `1.0.1+2`).
- **Kontakt-E-Mail** in `docs/DATENSCHUTZ.md` eintragen.

## 2. Upload-Schlüssel anlegen (einmalig, selbst ausführen)

Der Schlüssel beweist, dass Updates wirklich von dir kommen. **Gut aufbewahren** (z. B. Passwort-Manager + Backup außerhalb des Projektordners). Ohne ihn kannst du keine Updates mehr veröffentlichen.

In PowerShell (der Befehl fragt nach einem Passwort, das wählst du selbst):

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\getaddicted-upload.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Danach die Datei `android/key.properties` anlegen (steht in `.gitignore`, kommt **nie** ins Git):

```
storePassword=<dein Passwort>
keyPassword=<dein Passwort>
keyAlias=upload
storeFile=C:/Users/<Name>/getaddicted-upload.jks
```

Fehlt die Datei, signiert der Build mit dem Debug-Schlüssel (nur zum Testen).

## 3. Bauen

Für den Play Store (App Bundle):

```powershell
flutter build appbundle --release
```

Ergebnis: `build/app/outputs/bundle/release/app-release.aab`

Zum direkten Installieren / Weitergeben (APK):

```powershell
flutter build apk --release --split-per-abi
```

Ergebnis: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (für fast alle aktuellen Handys).

## 4. Vor dem Upload prüfen

- [ ] Auf einem echten Handy getestet (Nutzungszugriff, Stundenjob über Nacht, Widget, Limits, App-Sperre, Medienerkennung)
- [ ] `flutter test` grün, `flutter analyze` ohne Meldungen
- [ ] Release-APK ohne INTERNET-Berechtigung:
      `& "C:\Android\Sdk\build-tools\<Version>\aapt2.exe" dump permissions <apk>`
- [ ] Datenschutzerklärung online erreichbar (z. B. GitHub Pages oder ein öffentliches Gist), Link im Play Store hinterlegen
- [ ] Screenshots aus `docs/screenshots/` aktuell

## 5. Play Console

Texte und Antworten für die Formulare: `docs/PLAY_STORE.md`.

1. App anlegen (Name „GetAddicted“, kostenlos, App)
2. Store-Eintrag: Texte, Icon (512×512), Feature-Grafik (1024×500), mind. 2 Screenshots
3. Datensicherheit (Data Safety) ausfüllen
4. Berechtigungs-Erklärungen: `QUERY_ALL_PACKAGES`, Nutzungszugriff, Benachrichtigungszugriff
5. Interner Test → Geschlossener Test (Google verlangt für neue Entwicklerkonten einen geschlossenen Test mit mehreren Testern über 14 Tage) → Produktion

## Vor dem Store-Release: Testmodus abschalten

In `lib/version.dart` muss `testModeAvailable = false` stehen (Stand 02.12.2026: ist aus). Sonst kann jeder in den Einstellungen den Testmodus (10.000 Cookies, alles freigeschaltet) einschalten. War der Testmodus auf einem Gerät noch an, räumt die App die Testdaten beim nächsten Start selbst auf.
