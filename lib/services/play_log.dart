import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'rank_service.dart';

enum PlayEnd {
  /// 두는 중이거나, 두다가 앱을 닫음.
  open,

  /// 두다가 홈으로 나감.
  quit,

  /// 끝까지 둠.
  done,
}

/// 한 판의 기록. 이름이나 기기 정보는 담지 않는다.
class PlayRecord {
  PlayRecord(
      {required this.at,
      required this.mode,
      required this.stage,
      required this.target,
      this.day = 0,
      this.uid = ''})
      : seen = at;

  /// 시작 시각 (밀리초). 한 사람 안에서 기록을 구분하는 번호로도 쓴다.
  final int at;

  /// stage · daily · practice
  final String mode;
  final int stage;
  final int target;

  /// 오늘의 판 회차 (아니면 0).
  final int day;

  /// 보낸 사람의 익명 번호 (서버에서 받은 기록에만 있다).
  final String uid;

  /// 마지막으로 바뀐 시각.
  int seen;

  /// 판이 끝난 시각 (안 끝났으면 0).
  int doneAt = 0;
  PlayEnd end = PlayEnd.open;

  /// 내가 둔 수.
  int turns = 0;

  /// 판에 머문 시간. 앱을 내려 둔 시간은 빠진다. [rivalMs]는 그중 라이벌을 기다린 시간.
  int playMs = 0;
  int rivalMs = 0;

  int settleMs = 0;

  /// 정산을 끝까지 봤는지: seen · skip ('' = 정산 도중 닫음).
  String settle = '';
  int score = 0;
  int stars = 0;

  /// 정산 뒤 누른 버튼: next · retry · home ('' = 안 누름).
  String next = '';

  /// 아직 서버에 안 보낸 변경이 있는지.
  bool dirty = true;

  Map<String, Object> toMap() => {
        'at': at,
        'mode': mode,
        'stage': stage,
        'target': target,
        'day': day,
        'seen': seen,
        'doneAt': doneAt,
        'end': end.name,
        'turns': turns,
        'playMs': playMs,
        'rivalMs': rivalMs,
        'settleMs': settleMs,
        'settle': settle,
        'score': score,
        'stars': stars,
        'next': next,
      };

  static PlayRecord fromMap(Map<String, Object?> m) {
    int n(String k) => (m[k] as num?)?.toInt() ?? 0;
    String s(String k) => m[k] as String? ?? '';
    return PlayRecord(
        at: n('at'),
        mode: s('mode'),
        stage: n('stage'),
        target: n('target'),
        day: n('day'),
        uid: s('uid'))
      ..seen = n('seen')
      ..doneAt = n('doneAt')
      ..end = PlayEnd.values.asNameMap()[s('end')] ?? PlayEnd.open
      ..turns = n('turns')
      ..playMs = n('playMs')
      ..rivalMs = n('rivalMs')
      ..settleMs = n('settleMs')
      ..settle = s('settle')
      ..score = n('score')
      ..stars = n('stars')
      ..next = s('next');
  }
}

/// 기록 묶음의 요약. 두는 중일 수 있는 판과 아직 결과를 모르는 판은 비율에서 뺀다.
class PlayStats {
  PlayStats(List<PlayRecord> all, {required int now}) {
    final settled = [
      for (final r in all)
        if (r.end != PlayEnd.open || now - r.seen > againMs) r
    ];
    final done = [
      for (final r in settled)
        if (r.end == PlayEnd.done) r
    ];
    games = settled.length;
    unfinished = settled.length - done.length;
    medianMs = _median([for (final r in done) r.playMs]);
    medianTurns = _median([for (final r in done) r.turns]);
    final watched = done.where((r) => r.settle.isNotEmpty);
    settleSeen = watched.length;
    settleSkipped = watched.where((r) => r.settle == 'skip').length;
    for (final r in done) {
      final again = all.any((o) =>
          o.uid == r.uid && o.at >= r.doneAt && o.at - r.doneAt <= againMs);
      if (!again && now - r.doneAt <= againMs) continue;
      againOf++;
      if (again) this.again++;
    }
  }

  /// 판이 끝나고 이 시간 안에 다음 판을 시작하면 '한 판 더'로 센다.
  static const againMs = 10 * 60 * 1000;

  late final int games, unfinished, settleSeen, settleSkipped;

  /// 끝까지 둔 판의 가운데 값 (없으면 null).
  late final int? medianMs, medianTurns;
  int again = 0, againOf = 0;

  static int? _median(List<int> v) {
    if (v.isEmpty) return null;
    v.sort();
    final m = v.length ~/ 2;
    return v.length.isOdd ? v[m] : (v[m - 1] + v[m]) ~/ 2;
  }
}

enum _Clock { off, play, rival, settle }

/// 플레이 기록. 기기에 남기고, 동의한 사람 것만 서버로 보낸다.
/// 판을 시작할 때부터 저장해서 도중에 앱을 닫아도 '두다 만 판'으로 남는다.
class PlayLog extends ChangeNotifier {
  PlayLog(
      {RankService? server, DateTime Function()? now, int Function()? clock})
      : _server = server,
        _now = now ?? DateTime.now,
        _clock = clock ?? _uptime;

  static PlayLog I = PlayLog();

  static final _watch = Stopwatch()..start();
  static int _uptime() => _watch.elapsedMilliseconds;

  final RankService? _server;
  final DateTime Function() _now;

  /// 흐른 시간을 재는 시계 (기기 시각을 바꿔도 흔들리지 않게 따로 둔다).
  final int Function() _clock;

  RankService get server => _server ?? RankService.I;
  int get now => _now().millisecondsSinceEpoch;

  static const _keep = 200;

  /// 오래된 것부터.
  final List<PlayRecord> records = [];

  /// 서버로 보내도 되는지 (null = 아직 안 물어봄).
  bool? consent;
  bool get shouldAsk => server.enabled && consent == null;

  PlayRecord? _cur;
  _Clock _phase = _Clock.off;
  int _since = 0;
  bool _hidden = false;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      consent = p.getBool('playsConsent');
      records.clear();
      for (final s in p.getStringList('plays') ?? const <String>[]) {
        final m = (jsonDecode(s) as Map).cast<String, Object?>();
        records.add(PlayRecord.fromMap(m)..dirty = m['dirty'] == true);
      }
    } catch (_) {
      // 기록을 못 읽어도 게임은 그대로 켜져야 한다.
    }
    push();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList('plays', [
        for (final r in records) jsonEncode({...r.toMap(), 'dirty': r.dirty})
      ]);
    } catch (_) {}
  }

  Future<void> setConsent(bool yes) async {
    // 꺼 둔 동안의 기록은 다시 켜도 보내지 않는다.
    if (yes && consent == false) {
      for (final r in records) {
        r.dirty = false;
      }
    }
    consent = yes;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('playsConsent', yes);
    } catch (_) {}
    await _save();
    await push();
  }

  // ── 판 흐름 ──

  void begin(
      {required String mode,
      required int stage,
      required int target,
      int day = 0,
      bool resume = false}) {
    PlayRecord? r;
    if (resume) {
      // 두다 만 오늘의 판은 같은 기록에 이어서 센다.
      for (final o in records) {
        if (o.mode == mode && o.day == day && o.end != PlayEnd.done) r = o;
      }
    }
    if (r == null) {
      r = PlayRecord(
          at: now, mode: mode, stage: stage, target: target, day: day);
      records.add(r);
      if (records.length > _keep) records.removeAt(0);
    }
    r.end = PlayEnd.open;
    _cur = r;
    _switch(_Clock.play);
    _changed(send: true);
  }

  /// 내 수를 뒀다. [turns] = 지금까지 둔 수.
  void turn(int turns) {
    final r = _cur;
    if (r == null) return;
    r.turns = turns;
    _changed();
  }

  void rival(bool on) {
    if (_cur != null) _switch(on ? _Clock.rival : _Clock.play);
  }

  void finish({required int score, required int stars}) {
    final r = _cur;
    if (r == null) return;
    _switch(_Clock.settle);
    r
      ..end = PlayEnd.done
      ..doneAt = now
      ..score = score
      ..stars = stars;
    _changed(send: true);
  }

  /// 정산이 끝났다. '다시 보기'는 세지 않는다.
  void settled({required bool skipped}) {
    final r = _cur;
    if (r == null || r.settle.isNotEmpty) return;
    _switch(_Clock.off);
    r.settle = skipped ? 'skip' : 'seen';
    _changed(send: true);
  }

  /// 판을 떠난다: next · retry · home. 끝나기 전이면 '그만둔 판'.
  void leave(String next) {
    final r = _cur;
    if (r == null) return;
    _switch(_Clock.off);
    if (r.end == PlayEnd.done) {
      r.next = next;
    } else {
      r.end = PlayEnd.quit;
    }
    _changed(send: true);
    _cur = null;
  }

  /// 앱이 가려진 동안은 시간을 세지 않는다. 그대로 닫힐 수 있으니 여기서도 보낸다.
  void hide() {
    if (_hidden) return;
    _lap();
    _hidden = true;
    if (_cur != null) _changed(send: true);
  }

  void show() {
    _hidden = false;
    _since = _clock();
  }

  void _switch(_Clock to) {
    _lap();
    _phase = to;
  }

  void _lap() {
    final t = _clock(), ms = t - _since;
    _since = t;
    final r = _cur;
    if (r == null || _hidden) return;
    switch (_phase) {
      case _Clock.off:
        break;
      case _Clock.play:
        r.playMs += ms;
      case _Clock.rival:
        r.playMs += ms;
        r.rivalMs += ms;
      case _Clock.settle:
        r.settleMs += ms;
    }
  }

  void _changed({bool send = false}) {
    _lap();
    _cur!
      ..seen = now
      ..dirty = true;
    _save();
    if (send) push();
  }

  // ── 서버 ──

  Future<void>? _pushing;
  bool _again = false;

  /// 안 보낸 기록을 보낸다. 실패하면 다음 기회에 다시 보낸다.
  Future<void> push() {
    if (_pushing != null) {
      _again = true;
      return _pushing!;
    }
    return _pushing = _pushAll().whenComplete(() => _pushing = null);
  }

  Future<void> _pushAll() async {
    do {
      _again = false;
      for (final r in records.where((r) => r.dirty).toList()) {
        if (!server.enabled || consent != true) return;
        final sent = jsonEncode(r.toMap());
        try {
          final uid = await server.account();
          final fields = {...r.toMap(), 'uid': uid};
          await server.call('PATCH', '/plays/${uid}_${r.at}', {
            'fields': {
              for (final e in fields.entries)
                e.key: e.value is int
                    ? {'integerValue': '${e.value}'}
                    : {'stringValue': e.value}
            }
          });
          // 보내는 사이에 바뀌었으면 아직 안 보낸 것으로 남겨 둔다.
          if (jsonEncode(r.toMap()) == sent) r.dirty = false;
        } catch (_) {
          return;
        }
      }
      await _save();
    } while (_again);
  }

  /// 서버로 보낸 내 기록을 모두 지우고 보내기를 끈다. 기기의 기록은 남는다.
  Future<void> deleteSent() async {
    await setConsent(false);
    await _pushing;
    final uid = await server.account();
    while (true) {
      final docs = await _query({
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': 'uid'},
            'op': 'EQUAL',
            'value': {'stringValue': uid}
          }
        },
        'limit': 100,
      });
      if (docs.isEmpty) return;
      for (final d in docs) {
        final id = (d['name'] as String).split('/').last;
        await server.call('DELETE', '/plays/$id', const {});
      }
    }
  }

  Future<List<Map<String, dynamic>>> _query(Map<String, Object> q) async {
    final rows = (await server.call('POST', ':runQuery', {
      'structuredQuery': {
        'from': [
          {'collectionId': 'plays'}
        ],
        ...q,
      }
    }))['rows'] as List;
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        if (row['document'] case final Map<String, dynamic> d) d
    ];
  }

  /// 모두의 기록 (최근 [limit]판, 최근 것부터). 관리자로 등록한 계정만 읽을 수 있다.
  Future<List<PlayRecord>> everyone({int limit = 500}) async {
    final docs = await _query({
      'orderBy': [
        {
          'field': {'fieldPath': 'at'},
          'direction': 'DESCENDING'
        }
      ],
      'limit': limit,
    });
    return [
      for (final d in docs)
        PlayRecord.fromMap({
          for (final MapEntry(:key, :value)
              in (d['fields'] as Map<String, dynamic>).entries)
            key: (value as Map)['stringValue'] ??
                int.tryParse('${value['integerValue']}')
        })
    ];
  }
}
