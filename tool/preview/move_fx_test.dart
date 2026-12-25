// 착수 연출을 시간별로 찍어 눈으로 확인한다.
// 실행: flutter test tool/preview/move_fx_test.dart --update-goldens  → tool/preview/out/fx_*.png
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    final f = FontLoader('Pretendard');
    for (final w in ['Regular', 'Bold', 'ExtraBold']) {
      f.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await f.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  void film(String name, List<String> rows, (int, int) at, StoneKind kind,
          {List<Relic> relics = const [],
          List<int> times = const [300, 560, 760, 1000]}) =>
      testWidgets(name, (t) async {
        SharedPreferences.setMockInitialValues({'tutorialDone': true});
        t.view.physicalSize = const Size(780, 1688);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        final c = GameController(await Progress.load());
        c.startStage(0);
        c.beginStage();
        final b = c.stage!.board;
        for (var y = 0; y < rows.length; y++) {
          for (var x = 0; x < rows[y].length; x++) {
            final i = b.index(x, y);
            switch (rows[y][x]) {
              case 'R':
                b.cells[i] = Cell.rival;
              case 'M':
                b.takeAsMine(i, StoneKind.basic, 1);
              case 'X':
                b.takeAsMine(i, StoneKind.mult, 1);
            }
          }
        }
        c.run!.relics.addAll(relics);
        c.stage!.shop = [kind, StoneKind.twin, StoneKind.bomb];
        await t.pumpWidget(MokMokApp(controller: c));
        await t.pump(const Duration(milliseconds: 500));
        unawaited(c.tapCell(b.index(at.$1, at.$2)));
        await t.pump();
        var now = 0;
        for (final ms in [...times, 2900]) {
          while (now < ms) {
            await t.pump(const Duration(milliseconds: 20));
            now += 20;
          }
          await expectLater(find.byType(MaterialApp),
              matchesGoldenFile('out/fx_${name}_$ms.png'));
        }
        // 점수 막대를 누르고 있는 동안.
        final hold = await t.startGesture(const Offset(200, 95));
        await t.pump(const Duration(milliseconds: 100));
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('out/fx_${name}_peek.png'));
        await hold.up();
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 3));
      });

  film('setup', ['....R.', '.R....', '..M...', '...R..'], (3, 2),
      StoneKind.basic);
  film('line', ['....R.', '.R....', '.MM...', 'M..R..', 'X....R', 'M.....'],
      (3, 2), StoneKind.three);
  film('bomb', ['......', '.RRRR.', '......', 'M..M..', 'X....R', 'M.....'],
      (2, 2), StoneKind.bomb);
  film('relic', ['..R...', '....R.', 'R.....', '.MMM..', '...R..', '.R....'],
      (4, 3), StoneKind.basic,
      relics: [Relic.horizontal, Relic.fourMaster],
      times: [560, 780, 1060, 1280]);
  film('epic', ['..R...', '....R.', 'R.....', 'MMXM..', '...R..', '.R....'],
      (4, 3), StoneKind.five,
      relics: [Relic.horizontal, Relic.precision, Relic.edge, Relic.volume],
      times: [560, 780, 1160, 1400]);
  film('block', ['......', '.RR.R.', '......', '..M...', '......', 'M.....'],
      (3, 1), StoneKind.basic);
  film('flip', ['......', '.RRR..', '......', '.R.M..', '......', 'M.....'],
      (2, 2), StoneKind.flip);
}
