import 'package:material_ui/material_ui.dart';

import 'background/background_tasks.dart';
import 'data/database.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupBackgroundHarvest();
  runApp(TrackingApp(db: AppDatabase()));
}

class TrackingApp extends StatelessWidget {
  final AppDatabase db;

  const TrackingApp({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tracking-App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F5D8A)),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2F5D8A),
          brightness: Brightness.dark,
        ),
      ),
      home: HomeScreen(db: db),
    );
  }
}
