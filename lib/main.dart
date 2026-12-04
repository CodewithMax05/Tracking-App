import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'background/background_tasks.dart';
import 'data/secure_db.dart';
import 'screens/shell_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupBackgroundHarvest();
  final db = await openSecureDatabase();
  runApp(TrackingApp(state: AppState(db, autoRefresh: const Duration(minutes: 1))));
}

class TrackingApp extends StatelessWidget {
  final AppState state;

  const TrackingApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    // Farbthema aus dem Shop; "Mitternacht" ist immer dunkel
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final item = state.themeItem;
        final seed = item.seed ?? seedColor;
        final midnight = item.id == 'theme:midnight';
        // Winterzauber ist eine Winternacht: immer dunkel, damit der Schnee leuchtet
        final winter = item.id == 'theme:winter';
        // Regenbogen: eigenes Farbschema (neutral + bunte Akzente)
        final rainbow = item.id == 'theme:rainbow';
        // Galaxie (Level 50): tiefschwarzes All, immer dunkel
        final galaxy = item.id == 'theme:galaxy';
        return MaterialApp(
          title: 'GetAddicted',
          // Die App ist auf Deutsch, auch Kalender und Datumsangaben
          locale: const Locale('de'),
          supportedLocales: const [Locale('de')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          debugShowCheckedModeBanner: false,
          theme: midnight || winter || galaxy
              ? buildTheme(Brightness.dark, seed: seed, amoled: midnight || galaxy)
              : buildTheme(Brightness.light, seed: seed, rainbow: rainbow),
          darkTheme: buildTheme(
            Brightness.dark,
            seed: seed,
            amoled: midnight || galaxy,
            rainbow: rainbow,
          ),
          home: ShellScreen(state: state),
        );
      },
    );
  }
}
