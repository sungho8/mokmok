import 'package:flutter/material.dart';

import 'game_controller.dart';
import 'services/sfx.dart';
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
  // 효과음은 백그라운드로 불러옴 (기다리지 않음).
  Fx.I.init();
  runApp(MokMokApp(controller: GameController(progress)));
}

// 각 화면이 넘치지 않는 최소 높이 (test/scroll_test.dart로 잰 값 + 여유).
const kHomeMinH = 860.0;
const kIntroMinH = 900.0;
const kResultMinH = 680.0;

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
        // 화면 높이가 모자라면 스크롤 (버튼이 잘리지 않게).
        Screen.home =>
          FillScroll(minHeight: kHomeMinH, child: HomeScreen(c: c)),
        Screen.intro =>
          FillScroll(minHeight: kIntroMinH, child: IntroScreen(c: c)),
        Screen.game => GameScreen(c: c),
        Screen.settlement => SettlementScreen(c: c),
        Screen.result =>
          FillScroll(minHeight: kResultMinH, child: RunEndScreen(c: c)),
      };
}
