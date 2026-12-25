import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/bad_words.dart';

/// 순위표 한 줄.
class RankEntry {
  const RankEntry(this.name, this.score, this.stars,
      {this.me = false, this.uid = '', this.hidden = false});
  final String name;
  final int score;
  final int stars;
  final bool me;
  final String uid;

  /// 이 기기에서 숨겼거나 거친 말이 든 닉네임. 등수는 그대로 두고 이름만 가린다.
  final bool hidden;
}

/// 오늘의 판 순위. mine = 내 등수 (안 올렸으면 null).
class RankBoard {
  const RankBoard(this.top, {this.mine, required this.total});
  final List<RankEntry> top;
  final int? mine;
  final int total;
}

/// 오늘의 판 랭킹. Firebase 익명 로그인 + Firestore를 REST로 쓴다
/// (플러그인 없이 웹·앱이 같은 코드). 랭킹에 올라가는 것은 닉네임·점수·별뿐이고,
/// 사용자가 '랭킹에 올리기'를 누르기 전에는 보내지 않는다.
/// 플레이 기록(play_log.dart)도 같은 계정으로 보낸다 (따로 동의를 받는다).
///
/// 키는 빌드 때 넣는다: --dart-define=FIREBASE_API_KEY=…
/// 키가 없으면 [enabled]가 false고 화면에서 랭킹 칸이 사라진다.
class RankService extends ChangeNotifier {
  RankService({http.Client? client, String? apiKey, String? project})
      : _http = client ?? http.Client(),
        _key = apiKey ?? const String.fromEnvironment('FIREBASE_API_KEY'),
        _project = project ??
            const String.fromEnvironment('FIREBASE_PROJECT',
                defaultValue: 'mokmok-proto');

  static RankService I = RankService();

  final http.Client _http;
  final String _key;
  final String _project;
  static const _timeout = Duration(seconds: 8);

  bool get enabled => _key.isNotEmpty;

  /// 정해 둔 닉네임 (없으면 아직 랭킹에 참여하지 않음).
  String? name;

  /// 마지막으로 점수를 올린 회차.
  int submittedDay = 0;

  /// 점수를 올린 회차 전부 (지울 때 쓴다).
  Set<int> _days = {};

  /// 이 기기에서 숨긴 사용자.
  Set<String> _hidden = {};

  /// 서버에 지울 것이 있는지.
  bool get hasAccount => _refresh != null;

  String? _uid, _idToken, _refresh;
  DateTime _expires = DateTime(0);

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      name = p.getString('rankName');
      submittedDay = p.getInt('rankDay') ?? 0;
      _uid = p.getString('rankUid');
      _refresh = p.getString('rankRefresh');
      _hidden = {...?p.getStringList('rankHidden')};
      // 회차 목록을 저장하기 전에 올린 기록은 1회차부터 모두 본다.
      final days = p.getStringList('rankDays');
      _days = days != null
          ? {for (final d in days) int.parse(d)}
          : {for (var d = 1; d <= submittedDay; d++) d};
    } catch (_) {}
  }

  /// 닉네임 검사. 문제가 없으면 null.
  static NameProblem? checkName(String raw) {
    final n = raw.trim();
    if (n.runes.length < 2 || n.runes.length > 10) return NameProblem.length;
    if (!RegExp(r'^[0-9A-Za-z가-힣ぁ-んァ-ヶー々一-龥 _]+$').hasMatch(n)) {
      return NameProblem.letters;
    }
    if (hasBadWord(n)) return NameProblem.word;
    return null;
  }

  Uri _docs(String path, [Map<String, String>? q]) => Uri.https(
      'firestore.googleapis.com',
      '/v1/projects/$_project/databases/(default)/documents$path',
      q);

  Future<Map<String, dynamic>> _post(Uri uri, Object body,
      {bool auth = false, bool form = false, String method = 'POST'}) async {
    final res = await (switch (method) {
      'PATCH' => _http.patch,
      'DELETE' => _http.delete,
      _ => _http.post,
    })(uri,
            headers: {
              'Content-Type': form
                  ? 'application/x-www-form-urlencoded'
                  : 'application/json',
              if (auth) 'Authorization': 'Bearer $_idToken',
            },
            body: form ? body : jsonEncode(body))
        .timeout(_timeout);
    if (res.statusCode >= 400) throw RankException(res.statusCode);
    final j = jsonDecode(utf8.decode(res.bodyBytes));
    return j is List ? {'rows': j} : j as Map<String, dynamic>;
  }

  Future<void>? _signing;

  /// 익명 계정. 처음 한 번 만들고 다음부터는 같은 계정을 쓴다.
  /// 랭킹과 플레이 기록이 동시에 불러도 계정이 두 개 생기지 않게 한 번만 돈다.
  Future<void> _signIn() =>
      _signing ??= _doSignIn().whenComplete(() => _signing = null);

  /// 내 익명 번호.
  Future<String> account() async {
    await _signIn();
    return _uid!;
  }

  /// 로그인한 채로 Firestore 문서 주소를 부른다 ([method]는 POST · PATCH · DELETE).
  Future<Map<String, dynamic>> call(
      String method, String path, Object body) async {
    await _signIn();
    return _post(_docs(path), body, auth: true, method: method);
  }

  Future<void> _doSignIn() async {
    if (_idToken != null && DateTime.now().isBefore(_expires)) return;
    Map<String, dynamic> j;
    if (_refresh != null) {
      j = await _post(
          Uri.https('securetoken.googleapis.com', '/v1/token', {'key': _key}),
          {
            'grant_type': 'refresh_token',
            'refresh_token': _refresh!,
          },
          form: true);
      _idToken = j['id_token'] as String;
      _refresh = j['refresh_token'] as String;
      _uid = j['user_id'] as String;
    } else {
      j = await _post(
          Uri.https('identitytoolkit.googleapis.com', '/v1/accounts:signUp',
              {'key': _key}),
          {'returnSecureToken': true});
      _idToken = j['idToken'] as String;
      _refresh = j['refreshToken'] as String;
      _uid = j['localId'] as String;
    }
    final sec = int.tryParse('${j['expiresIn'] ?? j['expires_in']}') ?? 3600;
    _expires = DateTime.now().add(Duration(seconds: sec - 60));
    final p = await SharedPreferences.getInstance();
    await p.setString('rankUid', _uid!);
    await p.setString('rankRefresh', _refresh!);
  }

  /// 점수 올리기. 회차마다 한 번만 되고, 이미 올렸으면 조용히 넘어간다.
  Future<void> submit(
      {required int day,
      required String name,
      required int score,
      required int stars}) async {
    await _signIn();
    try {
      await _post(
          _docs('/daily/$day/scores', {'documentId': _uid!}),
          {
            'fields': {
              'name': {'stringValue': name.trim()},
              'score': {'integerValue': '$score'},
              'stars': {'integerValue': '$stars'},
            }
          },
          auth: true);
    } on RankException catch (e) {
      if (e.status != 409) rethrow; // 409 = 이미 올림
    }
    this.name = name.trim();
    submittedDay = day;
    _days.add(day);
    final p = await SharedPreferences.getInstance();
    await p.setString('rankName', this.name!);
    await p.setInt('rankDay', day);
    await p.setStringList('rankDays', [for (final d in _days) '$d']);
    notifyListeners();
  }

  /// 닉네임 신고. 콘솔의 reports에 쌓이고, 이 기기에서는 바로 숨긴다.
  Future<void> report(int day, RankEntry e) async {
    await hide(e);
    await _signIn();
    try {
      await _post(
          _docs('/reports', {'documentId': '${day}_${e.uid}_$_uid'}),
          {
            'fields': {
              'day': {'integerValue': '$day'},
              'target': {'stringValue': e.uid},
              'name': {'stringValue': e.name},
            }
          },
          auth: true);
    } on RankException catch (x) {
      if (x.status != 409) rethrow; // 409 = 이미 신고함
    }
  }

  Future<void> hide(RankEntry e) async {
    _hidden.add(e.uid);
    final p = await SharedPreferences.getInstance();
    await p.setStringList('rankHidden', _hidden.toList());
  }

  /// 서버에 올린 내 점수를 모두 지우고 익명 계정까지 없앤다.
  /// 플레이 기록은 PlayLog.deleteSent()로 먼저 지운다 (계정이 없으면 못 지운다).
  /// 도중에 실패하면 계정이 남아 있어 다시 시도할 수 있다.
  Future<void> deleteMine() async {
    if (_refresh == null) return;
    await _signIn();
    for (final d in _days) {
      await call('DELETE', '/daily/$d/scores/$_uid', const {});
    }
    await _post(
        Uri.https('identitytoolkit.googleapis.com', '/v1/accounts:delete',
            {'key': _key}),
        {'idToken': _idToken!});
    name = _uid = _idToken = _refresh = null;
    submittedDay = 0;
    _days = {};
    final p = await SharedPreferences.getInstance();
    for (final k in [
      'rankName',
      'rankDay',
      'rankDays',
      'rankUid',
      'rankRefresh'
    ]) {
      await p.remove(k);
    }
    notifyListeners();
  }

  /// 그날의 상위 [limit]명과 내 등수.
  Future<RankBoard> board(int day, {int? myScore, int limit = 20}) async {
    final rows = (await _post(_docs('/daily/$day:runQuery'), {
      'structuredQuery': {
        'from': [
          {'collectionId': 'scores'}
        ],
        'orderBy': [
          {
            'field': {'fieldPath': 'score'},
            'direction': 'DESCENDING'
          }
        ],
        'limit': limit,
      }
    }))['rows'] as List;
    final top = [
      for (final r in rows.cast<Map<String, dynamic>>())
        if (r['document'] case final Map<String, dynamic> d) _entry(d)
    ];
    final total = await _count(day);
    final posted = submittedDay == day && myScore != null;
    return RankBoard(top,
        total: total,
        mine: posted ? await _count(day, above: myScore) + 1 : null);
  }

  RankEntry _entry(Map<String, dynamic> d) {
    final f = d['fields'] as Map<String, dynamic>;
    int n(String k) =>
        int.tryParse('${(f[k] as Map?)?['integerValue'] ?? 0}') ?? 0;
    final name = '${(f['name'] as Map?)?['stringValue'] ?? ''}';
    final uid = '${d['name']}'.split('/').last;
    return RankEntry(name, n('score'), n('stars'),
        me: uid == _uid,
        uid: uid,
        hidden: _hidden.contains(uid) || hasBadWord(name));
  }

  Future<int> _count(int day, {int? above}) async {
    final rows = (await _post(_docs('/daily/$day:runAggregationQuery'), {
      'structuredAggregationQuery': {
        'aggregations': [
          {'alias': 'n', 'count': {}}
        ],
        'structuredQuery': {
          'from': [
            {'collectionId': 'scores'}
          ],
          if (above != null)
            'where': {
              'fieldFilter': {
                'field': {'fieldPath': 'score'},
                'op': 'GREATER_THAN',
                'value': {'integerValue': '$above'}
              }
            },
        }
      }
    }))['rows'] as List;
    final v = ((rows.first as Map)['result'] as Map)['aggregateFields'] as Map;
    return int.parse('${(v['n'] as Map)['integerValue']}');
  }
}

enum NameProblem { length, letters, word }

class RankException implements Exception {
  RankException(this.status);
  final int status;
  @override
  String toString() => 'RankException($status)';
}
