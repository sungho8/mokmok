import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/stages.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/services/music.dart';
import 'package:mokmok/services/sfx.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('효과음·음악 파일이 모두 있다', () {
    expect([
      for (final n in Snd.all)
        if (!File('assets/sfx/$n.wav').existsSync()) n,
      for (final t in Track.values)
        if (!File('assets/music/${t.name}.mp3').existsSync()) t.name,
    ], isEmpty);
  });

  test('화면마다 맞는 곡', () async {
    SharedPreferences.setMockInitialValues({});
    final c = GameController(await Progress.load());
    expect(c.track, Track.home);
    c.startStage(0);
    expect(c.track, Track.home);
    c.beginStage();
    expect(c.track, Track.game);
    c.startStage(stageDefs.indexWhere((d) => d.boss));
    c.beginStage();
    expect(c.track, Track.boss);
    // 오늘의 판은 보스 스테이지를 쓰더라도 보스 음악을 틀지 않는다.
    c.startDaily();
    c.beginStage();
    expect(c.track, Track.game);
    c.demoSettlement(fail: true);
    expect(c.track, isNull);
    c.goHome();
    expect(c.track, Track.home);
  });
}
