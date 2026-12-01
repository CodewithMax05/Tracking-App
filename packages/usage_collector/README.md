# usage_collector

Lokales Flutter-Plugin der Tracking-App. Liest über `UsageStatsManager` die Nutzungsdaten von Android aus und gibt sie an Dart weiter.

Es ist ein eigenes Plugin (statt Code in `MainActivity`), damit es auch im Hintergrund funktioniert: Wenn WorkManager die App ohne Oberfläche startet, werden nur Plugins automatisch registriert.

- Kotlin: `android/src/main/kotlin/com/codewithmax/usage_collector/`
- Dart: `lib/usage_collector.dart` (Klasse `UsageCollector`) und `lib/src/models.dart`
- Kanalname: `com.codewithmax.usage_collector`
