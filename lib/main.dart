import 'package:flutter/material.dart';

import 'game_controller.dart';
import 'services/storage.dart';
import 'ui/screens/game_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/intro_screen.dart';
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
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => PhoneFrame(
            // 정산은 밤 무대: 바깥 여백까지 어둡게.
            color: controller.screen == Screen.settlement
                ? const Color(0xFF060912)
                : C.bg,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              // 이전 화면은 바로 치우고 새 화면만 페이드인 (두 화면이 겹쳐 보이지 않게).
              layoutBuilder: (current, previous) =>
                  current ?? const SizedBox.shrink(),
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
        Screen.result => RunEndScreen(c: c),
      };
}
