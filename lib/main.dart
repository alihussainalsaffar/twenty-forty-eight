import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/game_controller.dart';
import 'ui/game_page.dart';
import 'ui/palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The best score and the options are kept on the device.
  final prefs = await SharedPreferences.getInstance();
  runApp(TileMergeApp(game: GameController(prefs: prefs)));
}

class TileMergeApp extends StatelessWidget {
  const TileMergeApp({super.key, required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tile Merge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: Palette.accent, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: GamePage(game: game),
    );
  }
}
