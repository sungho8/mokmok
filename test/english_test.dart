import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/lang.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/play_log.dart';
import 'package:mokmok/services/share_service.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => checkLang(AppLang.en);

/// [lang]으로 켰을 때 한글이 한 글자도 남지 않고, 넘치지도 않는지.
/// (돌·스테이지 이름은 처음 쓸 때 언어가 정해지므로 파일을 따로 둔다)
void checkLang(AppLang lang) {
  final hangul = RegExp('[ㄱ-ㅎㅏ-ㅣ가-힣]');
  setUpAll(() async {
    Lang.now = lang;
    final f = FontLoader('Pretendard');
    for (final w in ['Regular', 'Bold', 'ExtraBold']) {
      f.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await f.load();
  });
  tearDownAll(() => Lang.now = AppLang.ko);

  test('이름과 설명', () {
    final all = [
      for (final d in stoneDefs.values) ...[d.name, d.effect],
      for (final d in relicDefs.values) ...[d.name, d.effect, d.tag],
      for (final d in stageDefs) ...[
        d.name,
        d.boardLabel,
        d.featureLabel,
        for (final n in stageNotes(d)) ...[n.title, n.desc],
      ],
    ];
    expect(all.where(hangul.hasMatch), isEmpty);
    // 이름이 겹치면 정산에서 같은 효과로 합쳐진다.
    expect({for (final d in stoneDefs.values) d.name}.length, stoneDefs.length);
    expect({for (final d in relicDefs.values) d.name}.length, relicDefs.length);
  });

  final screens = <String, void Function(GameController)>{
    'home': (_) {},
    'home_mid': (c) => c.mapSeen = c.progress.maxCleared = 12,
    'collection': (c) {
      c.progress.runsFinished = 20;
      for (final r in Relic.values) {
        c.progress.useRelic(r);
      }
      c.openCollection();
    },
    'collection_new': (c) => c.openCollection(),
    'plays': (c) {
      c.plays.records
        ..clear()
        ..addAll([
          for (final end in PlayEnd.values)
            PlayRecord(at: 1, mode: 'daily', stage: 3, target: 150, day: 2)
              ..end = end
              ..settle = 'skip'
              ..next = 'retry',
          PlayRecord(at: 2, mode: 'stage', stage: 3, target: 150),
        ]);
      addTearDown(c.plays.records.clear);
      c.openPlays();
    },
    'tutorial': (c) => c.openTutorial(),
    'intro': (c) => c.startStage(29),
    'daily': (c) => c.startDaily(),
    'game': (c) {
      c.startStage(12);
      c.beginStage();
    },
    'relics': (c) {
      c.startStage(0);
      c.beginStage();
      c.relicOfferGrade = RelicGrade.rare;
      c.relicOffer = c.run!.offerRelics(RelicGrade.rare);
    },
    'settle': (c) => c.demoSettlement(fail: false),
    'settle_fail': (c) => c.demoSettlement(fail: true),
  };
  for (final MapEntry(key: name, value: setup) in screens.entries) {
    testWidgets(name, (t) async {
      SharedPreferences.setMockInitialValues({'tutorialDone': true});
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = GameController(await Progress.load());
      setup(c);
      await t.pumpWidget(MokMokApp(controller: c));
      final seen = <String>{};
      final cut = <String>{};
      void look() {
        for (final w in t.widgetList<RichText>(find.byType(RichText))) {
          final s = w.text.toPlainText();
          if (hangul.hasMatch(s)) seen.add(s);
        }
        for (final p
            in t.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          if (p.didExceedMaxLines) cut.add(p.text.toPlainText());
        }
      }

      for (var i = 0; i < (name.startsWith('settle') ? 330 : 20); i++) {
        await t.pump(const Duration(milliseconds: 50));
        look();
      }
      expect(seen, isEmpty);
      // 정산의 효과 이름 나열은 길면 줄이게 되어 있다.
      if (!name.startsWith('settle')) {
        expect(cut, isEmpty, reason: '잘린 글자');
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });
  }

  test('공유 글', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await Progress.load();
    p.finishDaily(
        day: 3, score: 5, stars: 0, bestLine: 0, board: 'mr', boardWidth: 2);
    expect(shareText(p), isNot(matches(hangul)));
  });
}
