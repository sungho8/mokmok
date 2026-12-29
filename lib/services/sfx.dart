import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'music.dart';

/// 효과음 이름 (assets/sfx/<이름>.wav).
/// 아래쪽 11개는 tool/music/compose.py, 나머지는 Kenney CC0 음원을 tool/import_sfx.sh 로 변환.
abstract final class Snd {
  static const tap = 'tap';
  static const place = 'place';
  static const rival = 'rival';
  static const chip = 'chip';
  static const mult = 'mult';
  static const big = 'big';
  static const epic = 'epic';
  static const minus = 'minus';
  static const bonus = 'bonus';
  static const goal = 'goal';
  static const fail = 'fail';
  static const relic = 'relic';
  static const pick = 'pick';
  static const reroll = 'reroll';
  static const bomb = 'bomb';

  /// 라이벌 돌이 내 돌로 · 라이벌 줄을 막음.
  static const flip = 'flip';
  static const guard = 'guard';

  /// 판 규칙: 이끼 · 물살 · 녹는 얼음 · 습격.
  static const moss = 'moss';
  static const tide = 'tide';
  static const melt = 'melt';
  static const raid = 'raid';

  /// 스테이지 시작 (보스는 따로) · 급수 상승 · 새 돌 해금 · 아직 안 됨.
  static const start = 'start';
  static const bossIn = 'boss_in';
  static const rankup = 'rankup';
  static const unlock = 'unlock';
  static const deny = 'deny';

  /// 줄 소리 12단계 (펜타토닉으로 한 단계씩 올라감).
  static const lineSteps = 12;
  static String line(int step) => 'line_${step.clamp(0, lineSteps - 1)}';
  static String star(int k) => 'star_${k.clamp(0, 2)}';

  static List<String> get all => [
        tap,
        place,
        rival,
        chip,
        mult,
        big,
        epic,
        minus,
        bonus,
        goal,
        fail,
        relic,
        pick,
        reroll,
        bomb,
        flip,
        guard,
        moss,
        tide,
        melt,
        raid,
        start,
        bossIn,
        rankup,
        unlock,
        deny,
        for (var i = 0; i < lineSteps; i++) line(i),
        for (var i = 0; i < 3; i++) star(i),
      ];
}

enum Buzz { tick, light, medium, heavy }

/// 효과음·음악·진동. 설정(켜기/끄기)은 기기에 저장된다.
/// 재생이 실패해도 게임은 그대로 진행되도록 오류는 삼킨다.
class Fx extends ChangeNotifier {
  Fx._();
  static final Fx I = Fx._();

  bool sound = true;
  bool haptics = true;
  bool get music => Music.I.on;

  final Map<String, AudioPool> _pools = {};
  SharedPreferences? _prefs;

  /// 앱 시작 때 한 번. 기다리지 않아도 된다 (불러오는 동안은 소리 없이 진행).
  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      sound = _prefs?.getBool('fx.sound') ?? true;
      haptics = _prefs?.getBool('fx.haptics') ?? true;
      Music.I.on = _prefs?.getBool('fx.music') ?? true;
      notifyListeners();
    } catch (_) {}
    try {
      // 다른 앱 음악을 끊지 않고, 무음 스위치를 따른다.
      // iOS ambient = 무음 스위치를 따르고 다른 소리와 섞임.
      // Android 는 오디오 포커스를 잡지 않음 (음악이 멈추지 않게).
      await AudioPlayer.global.setAudioContext(AudioContext(
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
      ));
    } catch (_) {}
    // 음악은 효과음을 다 불러올 때까지 기다리지 않는다.
    unawaited(Music.I.init());
    for (final name in Snd.all) {
      try {
        _pools[name] = await AudioPool.create(
          source: AssetSource('sfx/$name.wav'),
          maxPlayers: name.startsWith('line') ? 2 : 3,
        );
      } catch (e) {
        debugPrint('sfx $name: $e');
      }
    }
  }

  void play(String name, {double volume = 1}) {
    if (!sound) return;
    final p = _pools[name];
    if (p == null) return;
    unawaited(p.start(volume: volume).then((_) {}, onError: (_) {}));
  }

  void buzz(Buzz b) {
    if (!haptics) return;
    switch (b) {
      case Buzz.tick:
        HapticFeedback.selectionClick();
      case Buzz.light:
        HapticFeedback.lightImpact();
      case Buzz.medium:
        HapticFeedback.mediumImpact();
      case Buzz.heavy:
        HapticFeedback.heavyImpact();
    }
  }

  void toggleSound() {
    sound = !sound;
    _prefs?.setBool('fx.sound', sound);
    if (sound) play(Snd.tap);
    notifyListeners();
  }

  void toggleMusic() {
    Music.I.setOn(!music);
    _prefs?.setBool('fx.music', music);
    play(Snd.tap);
    notifyListeners();
  }

  void toggleHaptics() {
    haptics = !haptics;
    _prefs?.setBool('fx.haptics', haptics);
    buzz(Buzz.medium);
    notifyListeners();
  }
}
