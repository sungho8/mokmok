import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 한 판을 끝까지 두면 정산이 시작될 때 진행도가 저장되는지.
/// (결과 화면을 정산 끝 패널로 합치면서, 저장 시점을 정산 시작으로 옮김)
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GameController.pace = 0);
  tearDownAll(() => GameController.pace = 1);

  test('판이 끝나면 정산 전에 진행도 저장', () async {
    SharedPreferences.setMockInitialValues({});
    final c = GameController(await Progress.load());
    c.startStage(0);
    c.beginStage();

    for (var guard = 0; c.screen == Screen.game && guard < 400; guard++) {
      if (c.relicOffer != null) {
        c.pickRelic(c.relicOffer!.first);
        continue;
      }
      final s = c.stage!;
      final r = c.run!;
      var placed = false;
      for (var slot = 0; slot < s.shop.length && !placed; slot++) {
        if (!s.inMultiPlacement) c.selectSlot(slot);
        for (final i in s.board.empties) {
          if (r.canPlace(s, i)) {
            await c.tapCell(i);
            placed = true;
            break;
          }
        }
      }
      expect(placed, isTrue, reason: '둘 곳이 없음');
    }

    expect(c.screen, Screen.settlement);
    expect(c.progress.runsFinished, 1);
    expect(c.newlyUnlocked, isNotEmpty);
    expect(c.progress.maxCleared, c.lastPassed ? 1 : 0);
    expect(c.stageUnlocked, c.lastPassed);
    expect(c.hasNextStage, c.lastPassed);

    // 기기에도 저장됐는지 (정산을 끝까지 안 봐도 남는다). 저장은 비동기라 잠깐 기다림.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final reloaded = await Progress.load();
    expect(reloaded.runsFinished, 1);
    expect(reloaded.maxCleared, c.progress.maxCleared);
    expect(reloaded.starsOf(1), c.lastStars);
    expect(reloaded.bestScores[1], c.result!.total);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
