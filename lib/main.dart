import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'game_controller.dart';
import 'core/lang.dart';
import 'services/music.dart';
import 'services/play_log.dart';
import 'services/rank_service.dart';
import 'services/sfx.dart';
import 'services/storage.dart';
import 'ui/screens/collection_screen.dart';
import 'ui/screens/game_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/intro_screen.dart';
import 'ui/screens/plays_screen.dart';
import 'ui/screens/settlement_screen.dart';
import 'ui/screens/tutorial_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Lang.now = Lang.pick(WidgetsBinding.instance.platformDispatcher.locales
      .map((l) => l.languageCode));
  final progress = await Progress.load();
  await RankService.I.load();
  await PlayLog.I.load();
  AppLifecycleListener(onHide: () {
    PlayLog.I.hide();
    Music.I.hide();
  }, onShow: () {
    PlayLog.I.show();
    Music.I.show();
  });
  // 효과음은 백그라운드로 불러옴 (기다리지 않음).
  Fx.I.init();
  final controller = GameController(progress);
  // 화면이 바뀔 때만 곡을 고른다 (정산 끝의 음악은 정산 화면이 켠다).
  Screen? last;
  void pickTrack() {
    if (controller.screen == last) return;
    last = controller.screen;
    Music.I.play(controller.track);
  }

  controller.addListener(pickTrack);
  pickTrack();
  runApp(Listener(
    onPointerUp: (_) => Music.I.wake(),
    child: MokMokApp(controller: controller),
  ));
}

class MokMokApp extends StatelessWidget {
  const MokMokApp({super.key, required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: L('목목', 'MokMok'),
      debugShowCheckedModeBanner: false,
      // 입력칸 메뉴(붙여넣기 등)와 한자 글꼴 모양도 같은 언어로.
      locale: Locale(Lang.now.code),
      supportedLocales: [for (final l in AppLang.all) Locale(l.code)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(),
      home: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => PhoneFrame(
            // 정산은 밤 무대: 바깥 여백까지 어둡게.
            color: controller.screen == Screen.settlement
                ? const Color(0xFF060912)
                // 홈 지도는 화면 끝까지, 넓은 화면의 옆 여백은 풀색.
                : controller.screen == Screen.home
                    ? const Color(0xFFDDF6E4)
                    : C.bg,
            full: controller.screen == Screen.home,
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
        Screen.collection => CollectionScreen(c: c),
        Screen.plays => PlaysScreen(c: c),
        Screen.tutorial => TutorialScreen(c: c),
        Screen.intro => IntroScreen(c: c),
        Screen.game => GameScreen(c: c),
        Screen.settlement => SettlementScreen(c: c),
      };
}
