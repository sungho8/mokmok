import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/lang.dart';

import '../tool/l10n.dart';

void main() {
  tearDown(() => Lang.now = AppLang.ko);
  final scan = scanWords();

  test('모든 문구를 번역표로 옮길 수 있다', () {
    expect(scan.bad, isEmpty, reason: r'문구 안에는 $ 대신 {0}을 쓰고 값은 뒤에 넘긴다');
    expect(scan.words.length, greaterThan(400));
    for (final MapEntry(key: ko, value: en) in scan.words.entries) {
      expect(slots(ko).containsAll(slots(en)), isTrue, reason: '$ko / $en');
    }
  });

  // 한국어·영어 말고 더한 언어마다.
  for (final l in AppLang.all.skip(2)) {
    test('${l.code}: 빠진 번역과 안 맞는 자리', () {
      expect([
        for (final k in scan.words.keys)
          if ((l.words[k] ?? '').isEmpty) k
      ], isEmpty, reason: 'dart run tool/l10n.dart ${l.code}');
      expect([
        for (final MapEntry(key: ko, value: en) in scan.words.entries)
          // 조사처럼 한국어에만 있는 자리는 빼도 된다.
          if (!slots(l.words[ko]!).containsAll(slots(en)) ||
              !slots(ko).containsAll(slots(l.words[ko]!)))
            ko
      ], isEmpty);
    });
  }

  test('번역표에 있으면 번역, 없거나 비었으면 영어', () {
    Lang.now = const AppLang('xx', {'{0}명 중 {1}등': '{1}/{0}', '도전': ''});
    expect(L('{0}명 중 {1}등', '#{1} of {0}', [9, 2]), '2/9');
    expect(L('도전', 'Play'), 'Play');
    expect(L('목표 {0}', 'Goal {0}', [150]), 'Goal 150');
  });

  test('기기 언어 고르기', () {
    expect(Lang.pick(['ko', 'en']), AppLang.ko);
    expect(Lang.pick(['fr', 'ko']), AppLang.ko);
    expect(Lang.pick(['ja', 'en']), AppLang.ja);
    expect(Lang.pick(['fr']), AppLang.en);
    expect(Lang.pick([]), AppLang.en);
  });
}
