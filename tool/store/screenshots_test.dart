// App Store 스크린샷을 만든다. 화면이 바뀌면 다시 돌리면 된다.
// 실행: flutter test tool/store --update-goldens --dart-define=SHOT_LANG=ko
//       (영어 en, 일본어 ja + --dart-define=JP_FONT=폴더)  → tool/store/out/{언어}/
//       올리기 전에 python3 tool/store/flatten.py 로 투명 채널을 뺀다.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/lang.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/storage.dart';
import 'package:mokmok/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _lang = String.fromEnvironment('SHOT_LANG', defaultValue: 'ko');

const _jpFont = String.fromEnvironment('JP_FONT');

String _t(String ko, String en, String ja) =>
    switch (_lang) { 'ko' => ko, 'ja' => ja, _ => en };

/// 아이폰 6.9인치와 6.3인치 (논리 크기 × 3).
const _sizes = {'6.9': Size(440, 956), '6.3': Size(402, 874)};

void main() {
  Lang.now =
      AppLang.all.firstWhere((l) => l.code == _lang); // 아래 제목이 바로 정해지므로 맨 먼저
  setUpAll(() async {
    final f = FontLoader('Pretendard');
    for (final w in ['Regular', 'Bold', 'ExtraBold']) {
      // 앱의 Pretendard에는 한자가 거의 없다. 폰에서는 시스템 글꼴이 채우지만
      // 여기서는 Pretendard JP(Regular·Bold·ExtraBold.otf)를 둔 폴더를 알려 줘야 한다.
      f.addFont(_jpFont.isEmpty
          ? rootBundle.load('assets/fonts/Pretendard-$w.otf')
          : File('$_jpFont/$w.otf')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)));
    }
    await f.load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  void board(GameController c) {
    c.startStage(12);
    c.beginStage();
    final s = c.stage!, b = s.board;
    final free = b.empties;
    for (var k = 0; k < free.length * 0.55; k++) {
      final i = free[(k * 7 + 3) % free.length];
      if (b.cells[i] != Cell.empty) continue;
      k % 3 == 2
          ? b.cells[i] = Cell.rival
          : b.takeAsMine(i, k.isEven ? StoneKind.basic : StoneKind.mult, 1);
    }
    s.shop = [StoneKind.heart, StoneKind.crown, StoneKind.dragon];
    c.selectSlot(1);
  }

  final shots = <(String, String, int, void Function(GameController))>[
    (
      '1_game',
      _t('돌을 이어\n점수를 터뜨리세요', 'Line up stones.\nBlow up the score.',
          '石をつないで\nスコアを爆発させよう'),
      900,
      board
    ),
    (
      '2_settle',
      _t('마지막에 몰아치는\n짜릿한 정산', 'One big finish\nevery game', '最後に押し寄せる\n爽快な精算'),
      9000,
      (c) => c.demoSettlement(fail: false)
    ),
    (
      '3_relic',
      _t('유물 50종으로\n매번 다른 빌드', '50 relics.\nA new build every time.',
          'レリック50種\n毎回ちがう展開'),
      900,
      (c) {
        board(c);
        c.stage!.turn = 11;
        c.relicOfferGrade = RelicGrade.rare;
        c.relicOffer = c.run!.offerRelics(RelicGrade.rare);
      }
    ),
    (
      '4_map',
      _t('50개 스테이지,\n10곳의 지역', '50 stages\nacross 10 lands', '50ステージ\n10の地域'),
      900,
      (c) {
        c.progress.maxCleared = c.mapSeen = 22;
        c.progress.runsFinished = 8;
        c.progress.stars = {for (var i = 1; i <= 22; i++) i: 1 + i % 3};
        c.progress.rank = 14;
      }
    ),
    (
      '5_collection',
      _t('돌 65종을\n모두 모아 보세요', 'Collect\nall 65 stones', '石65種を\n集めよう'),
      900,
      (c) {
        c.progress.runsFinished = 9;
        c.openCollection();
      }
    ),
  ];

  for (final MapEntry(key: inch, value: size) in _sizes.entries) {
    for (final (name, title, ms, setup) in shots) {
      testWidgets('$inch $name', (t) async {
        SharedPreferences.setMockInitialValues({'tutorialDone': true});
        t.view.physicalSize = size * 3;
        t.view.devicePixelRatio = 3;
        addTearDown(t.view.reset);
        final c = GameController(await Progress.load());
        setup(c);
        await t.pumpWidget(_Poster(
            key: const ValueKey('poster'),
            title: title,
            size: size,
            child: MokMokApp(controller: c)));
        for (var i = 0; i < ms ~/ 50; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        await expectLater(find.byKey(const ValueKey('poster')),
            matchesGoldenFile('out/$_lang/${inch}_$name.png'));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 3));
      });
    }
  }
}

/// 위에 제목, 아래에 폰 모양으로 자른 실제 화면.
class _Poster extends StatelessWidget {
  const _Poster(
      {super.key,
      required this.title,
      required this.size,
      required this.child});
  final String title;
  final Size size;
  final Widget child;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFF9BE3B9),
          child: Column(children: [
            const SizedBox(height: 44),
            SizedBox(
              height: 96,
              child: Text(title,
                  textAlign: TextAlign.center,
                  style: ts(34,
                          w: FontWeight.w800,
                          h: 1.3,
                          c: const Color(0xFF0E3B27))
                      .copyWith(fontFamily: 'Pretendard')),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: FittedBox(
                  child: Container(
                    decoration: BoxDecoration(
                        color: const Color(0xFF111827),
                        borderRadius: BorderRadius.circular(56)),
                    padding: const EdgeInsets.all(10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(46),
                      child: SizedBox.fromSize(
                        size: size,
                        child: MediaQuery(
                          data: MediaQueryData(
                              size: size,
                              devicePixelRatio: 3,
                              padding:
                                  const EdgeInsets.only(top: 20, bottom: 20)),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}
