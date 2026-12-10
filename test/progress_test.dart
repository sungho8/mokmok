import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('별 개수: 목표 / 1.5배 / 2배', () {
    expect([-5, 149, 150, 224, 225, 299, 300].map((t) => starsFor(t, 150)),
        [0, 0, 1, 1, 2, 2, 3]);
  });

  test('저장하고 다시 불러오기', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await Progress.load();
    p.stars[3] = 2;
    p.bestScores[3] = -7;
    await p.save();
    final q = await Progress.load();
    expect(q.stars, {3: 2});
    expect(q.bestScores, {3: -7});
  });

  test('별점 저장 전에 깬 스테이지는 별 1개', () async {
    SharedPreferences.setMockInitialValues({'maxCleared': 2});
    final p = await Progress.load();
    expect([p.starsOf(1), p.starsOf(2), p.starsOf(3)], [1, 1, 0]);
    expect(p.totalStars(30), 2);
  });

  test('저장값이 깨져 있어도 무시하고 시작', () async {
    SharedPreferences.setMockInitialValues({
      'stageStars': <String>['x', '1:', '2:3'],
    });
    expect((await Progress.load()).stars, {2: 3});
  });

  test('정산 데모는 별을 저장하지 않음', () async {
    SharedPreferences.setMockInitialValues({});
    final c = GameController(await Progress.load());
    c.demoSettlement(fail: false);
    expect(c.lastStars, greaterThan(0));
    expect(c.progress.stars, isEmpty);
    expect(c.progress.bestScores, isEmpty);
  });
}
