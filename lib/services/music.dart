import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 배경음악 (assets/music/<이름>.mp3, tool/music/compose.py 로 만듦).
enum Track { home, game, boss }

/// 한 번에 한 곡. 곡이 바뀌면 앞 곡을 줄이고 새 곡을 키운다.
/// 재생이 실패해도 게임은 그대로 진행되도록 오류는 삼킨다.
class Music {
  Music._();
  static final Music I = Music._();

  bool on = true;

  /// 지금 화면에 어울리는 곡 (꺼져 있어도 기억해 둔다). null = 조용히.
  Track? get track => _track;
  Track? _track;

  AudioPlayer? _player;

  /// 플레이어에 올라가 있는 곡과, 실제로 소리가 나기 시작했는지.
  Track? _loaded;
  bool _sounding = false;
  bool _hidden = false;
  double _volume = 0;
  int _gen = 0;

  static const _step = Duration(milliseconds: 40);

  Future<void> init() async {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(['Fluid (R3) GM SoundFont'],
          await rootBundle.loadString('assets/music/LICENSE-fluidr3.txt'));
    });
    try {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.loop);
      _player = p;
    } catch (e) {
      debugPrint('music: $e');
    }
    await _sync();
  }

  void play(Track? t) {
    if (t == _track) return;
    _track = t;
    unawaited(_sync());
  }

  void setOn(bool v) {
    on = v;
    unawaited(_sync());
  }

  /// 앱을 내리면 멈추고, 돌아오면 이어서.
  void hide() {
    _hidden = true;
    unawaited(_sync(fade: false));
  }

  void show() {
    _hidden = false;
    unawaited(_sync());
  }

  /// 웹은 화면을 한 번 누르기 전에는 소리를 막는다. 누를 때마다 불러서 막힌 곡을 살린다.
  void wake() {
    if (!_sounding && _wanted != null && _loaded == _wanted) {
      unawaited(_start(_gen));
    }
  }

  Track? get _wanted => on && !_hidden ? _track : null;

  Future<void> _sync({bool fade = true}) async {
    final p = _player;
    if (p == null) return;
    final gen = ++_gen;
    final want = _wanted;
    try {
      if (_loaded != null && _loaded != want) {
        if (_sounding && fade && !await _fadeTo(0, 400, gen)) return;
        await p.pause();
        _sounding = false;
        if (gen != _gen) return;
      }
      if (want == null) return;
      if (_loaded != want) {
        _loaded = null;
        await p.setSource(AssetSource('music/${want.name}.mp3'));
        if (gen != _gen) return;
        _loaded = want;
        _volume = 0;
      }
      await _start(gen);
    } catch (e) {
      debugPrint('music: $e');
    }
  }

  Future<void> _start(int gen) async {
    try {
      await _player!.setVolume(_volume);
      // 웹에서 막히면 누를 때까지 끝나지 않는다 (또는 오류). 그때는 wake()가 다시 부른다.
      await _player!.resume();
      if (gen != _gen) return;
      _sounding = true;
      await _fadeTo(1, 900, gen);
    } catch (e) {
      debugPrint('music: $e');
    }
  }

  /// 도중에 다른 곡으로 바뀌면 false.
  Future<bool> _fadeTo(double to, int ms, int gen) async {
    final from = _volume;
    final n = (ms * (to - from).abs() / _step.inMilliseconds).ceil();
    for (var k = 1; k <= n; k++) {
      await Future<void>.delayed(_step);
      if (gen != _gen) return false;
      _volume = from + (to - from) * k / n;
      await _player!.setVolume(_volume);
    }
    return gen == _gen;
  }
}
