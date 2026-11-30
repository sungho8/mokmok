import 'package:flutter/material.dart';

import 'game_controller.dart';
import 'services/storage.dart';
import 'ui/screens/game_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/intro_screen.dart';
import 'ui/screens/relic_screen.dart';
import 'ui/screens/run_end_screen.dart';
import 'ui/screens/settlement_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final progress = await Progress.load();
  runApp(MokMokApp(controller: GameController(progress)));
}

class MokMokApp extends StatelessWidget {
  const MokMokApp({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '목목',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Scaffold(
        body: PhoneFrame(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: KeyedSubtree(
                key: ValueKey(controller.screen),
                child: _screen(controller),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _screen(GameController c) => switch (c.screen) {
        Screen.home => HomeScreen(c: c),
        Screen.intro => IntroScreen(c: c),
        Screen.game => GameScreen(c: c),
        Screen.settlement => SettlementScreen(c: c),
        Screen.relic => RelicScreen(c: c),
        Screen.runEnd => RunEndScreen(c: c),
      };
}
