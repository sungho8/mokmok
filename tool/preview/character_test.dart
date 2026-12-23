// 캐릭터를 크게 그려 눈으로 확인한다.
// 실행: flutter test tool/preview/character_test.dart --update-goldens  → tool/preview/out/
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/ui/widgets/mok_character.dart';

void main() {
  testWidgets('character', (t) async {
    t.view.physicalSize = const Size(1000, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Widget mok(double s, MokPainter p) => Padding(
        padding: const EdgeInsets.all(8),
        child: CustomPaint(size: Size.square(s), painter: p));
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFBFEFCB),
        body: Column(children: [
          Row(children: [
            mok(260, MokPainter(band: bandColorFor(18))),
            mok(
                260,
                MokPainter(
                    band: bandColorFor(9), mood: MokMood.joy, sway: 0.25)),
          ]),
          Row(children: [
            mok(120, MokPainter(band: bandColorFor(18), blink: true)),
            mok(120, MokPainter(band: bandColorFor(14), mood: MokMood.worry)),
            mok(120, MokPainter(band: bandColorFor(3), mood: MokMood.sad)),
            mok(120, MokPainter(band: bandColorFor(1), squash: 0.8)),
            mok(120,
                const MokPainter(skin: MokSkin.rival, mood: MokMood.angry)),
            mok(120,
                const MokPainter(skin: MokSkin.locked, mood: MokMood.angry)),
          ]),
          Row(children: [
            for (final r in [18, 14, 11, 8, 5, 3, 1])
              mok(64, MokPainter(band: bandColorFor(r))),
            mok(36, const MokPainter(skin: MokSkin.rival, mood: MokMood.angry)),
          ]),
        ]),
      ),
    ));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('out/character.png'));
  });
}
