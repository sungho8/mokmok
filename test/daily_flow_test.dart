import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/services/rank_service.dart';
import 'package:mokmok/services/share_service.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var now = DateTime(2026, 12, 25, 10);
  setUpAll(() => GameController.pace = 0);
  tearDownAll(() => GameController.pace = 1);

  Future<GameController> fresh() async =>
      GameController(await Progress.load(), now: () => now);

  /// 첫 번째로 둘 수 있는 칸에 계속 둔다. [turns]만큼만.
  Future<void> play(GameController c, {int turns = 999}) async {
    for (var n = 0; c.screen == Screen.game && n < turns; n++) {
      if (c.relicOffer != null) {
        c.pickRelic(c.relicOffer![n % 3]);
        continue;
      }
      final s = c.stage!;
      if (n == 1) c.reroll();
      if (n == 2) c.toggleLock();
      if (!s.inMultiPlacement) c.selectSlot(n % s.shop.length);
      final open = [
        for (var i = 0; i < s.board.cells.length; i++)
          if (c.run!.canPlace(s, i)) i
      ];
      if (open.isEmpty) {
        c.selectSlot(0);
        continue;
      }
      await c.tapCell(open[n * 7 % open.length]);
    }
  }

  String snap(GameController c) => [
        c.stage!.board.cells.map((e) => e.index).join(),
        c.stage!.board.kinds,
        c.stage!.shop,
        c.run!.relics,
        c.stage!.turn,
        c.stage!.rerollsLeft,
        c.stage!.locked,
      ].join('|');

  test('두다 끄고 다시 켜면 똑같은 판이 이어진다', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await fresh();
    a.startDaily();
    expect(a.mode, PlayMode.daily);
    a.beginStage();
    await play(a, turns: 8);
    final before = snap(a);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final b = await fresh();
    expect(b.dailyStarted, isTrue);
    final saved = Map.of(b.progress.stoneUses);
    b.openDaily(); // 시작 화면 없이 바로 판으로
    expect(b.screen, Screen.game);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(snap(b), before);
    expect(b.relicOffer, a.relicOffer);
    // 되살리는 동안에는 사용 횟수를 다시 세지 않는다.
    expect(b.progress.stoneUses, saved);
    expect(
        a.progress.stoneUses.values.fold(0, (x, y) => x + y), greaterThan(5));
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('끝내면 기록되고, 같은 날은 연습, 다음 날은 연속 2일', () async {
    SharedPreferences.setMockInitialValues({});
    final c = await fresh();
    c.startDaily();
    c.beginStage();
    await play(c);
    expect(c.screen, Screen.settlement);
    final p = c.progress;
    expect(p.dailyDay, 3);
    expect(p.dailyScore, c.result!.total);
    expect(p.dailyStreak, 1);
    expect(p.dailyLog, isEmpty);
    // 스테이지 진행도·해금은 건드리지 않는다.
    expect(p.runsFinished, 0);
    expect(p.maxCleared, 0);
    expect(p.dailyBoard.length, c.stage!.board.cells.length);

    c.startDaily();
    expect(c.mode, PlayMode.practice);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    now = DateTime(2026, 12, 26, 9);
    final d = await fresh();
    expect(d.dailyDone, isFalse);
    expect(d.progress.streakOn(d.today), 1);
    d.progress.finishDaily(
        day: d.today,
        score: 1,
        stars: 0,
        bestLine: 0,
        board: '',
        boardWidth: 0);
    expect(d.progress.dailyStreak, 2);
    // 하루를 건너뛰면 끊긴다.
    expect(d.progress.streakOn(d.today + 2), 0);
    expect(d.progress.dailyMaxStreak, 2);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('공유 글: 판 모양 그대로 격자', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await Progress.load();
    p.finishDaily(
        day: 3,
        score: 1240,
        stars: 2,
        bestLine: 90,
        board: 'mMrx-m',
        boardWidth: 3);
    expect(shareText(p), '목목 오늘의 판 #3\n1240점 ★★☆\n🟢🟡🟠\n⬛⬜🟢\n$kPlayUrl');
  });

  test('판 부호: 가장 큰 줄은 대문자, 라이벌·잠김·구멍', () {
    final b = Board.mask(['...', 'RL#']);
    for (var i = 0; i < 3; i++) {
      b.takeAsMine(i, StoneKind.basic, 1);
    }
    expect(encodeBoard(b, Scorer.score(b, const {})), 'MMMrx-');
  });

  group('랭킹', () {
    test('닉네임 검사', () {
      expect(RankService.checkName('목목이'), isNull);
      expect(RankService.checkName(' a '), NameProblem.length);
      expect(RankService.checkName('열한글자가넘는닉네임이다'), NameProblem.length);
      expect(RankService.checkName('<b>hi'), NameProblem.letters);
      expect(RankService.checkName('시 1발'), NameProblem.word);
      expect(RankService.checkName('FuCk_you'), NameProblem.word);
    });

    test('키가 없으면 꺼져 있고 아무것도 보내지 않는다', () {
      expect(RankService(apiKey: '').enabled, isFalse);
    });

    test('올리기 → 등수. 두 번째 실행은 같은 계정을 쓴다', () async {
      SharedPreferences.setMockInitialValues({});
      final docs = <String, Map<String, dynamic>>{};
      final calls = <String>[];
      final reports = <String>[];
      final client = MockClient((r) async {
        calls.add('${r.url.host}${r.url.path}');
        http.Response ok(Object o) => http.Response(jsonEncode(o), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
        final p = r.url.path;
        if (p.endsWith(':signUp')) {
          return ok({
            'idToken': 'T1',
            'refreshToken': 'R1',
            'localId': 'me',
            'expiresIn': '3600'
          });
        }
        if (p == '/v1/token') {
          expect(r.bodyFields['refresh_token'], 'R1');
          return ok({
            'id_token': 'T2',
            'refresh_token': 'R1',
            'user_id': 'me',
            'expires_in': '3600'
          });
        }
        if (r.method == 'DELETE') {
          expect(r.headers['Authorization'], startsWith('Bearer T'));
          docs.remove(p.split('/').last);
          return ok({});
        }
        final q = r.body.isEmpty ? null : jsonDecode(r.body);
        if (p.endsWith('accounts:delete')) {
          expect(q['idToken'], startsWith('T'));
          return ok({});
        }
        if (p.endsWith('/reports')) {
          reports.add(r.url.queryParameters['documentId']!);
          return ok({});
        }
        if (p.endsWith(':runQuery')) {
          final l = docs.entries.toList()
            ..sort((a, b) => int.parse(b.value['score']['integerValue'])
                .compareTo(int.parse(a.value['score']['integerValue'])));
          return ok(l.isEmpty
              ? [
                  {'readTime': 'x'}
                ]
              : [
                  for (final e in l)
                    {
                      'document': {
                        'name': 'x/daily/3/scores/${e.key}',
                        'fields': e.value
                      }
                    }
                ]);
        }
        if (p.endsWith(':runAggregationQuery')) {
          final w = q['structuredAggregationQuery']['structuredQuery']['where'];
          final above = w == null
              ? null
              : int.parse(w['fieldFilter']['value']['integerValue']);
          final n = docs.values
              .where((d) =>
                  above == null ||
                  int.parse(d['score']['integerValue']) > above)
              .length;
          return ok([
            {
              'result': {
                'aggregateFields': {
                  'n': {'integerValue': '$n'}
                }
              }
            }
          ]);
        }
        expect(r.headers['Authorization'], startsWith('Bearer T'));
        final id = r.url.queryParameters['documentId']!;
        if (docs.containsKey(id)) return http.Response('{}', 409);
        docs[id] = (q['fields'] as Map).cast<String, dynamic>();
        return ok({});
      });
      docs['a'] = {
        'name': {'stringValue': '일등'},
        'score': {'integerValue': '900'},
        'stars': {'integerValue': '3'}
      };
      docs['b'] = {
        'name': {'stringValue': '삼등'},
        'score': {'integerValue': '100'},
        'stars': {'integerValue': '1'}
      };

      final s = RankService(client: client, apiKey: 'k');
      expect((await s.board(3, myScore: 500)).mine, isNull);
      await s.submit(day: 3, name: ' 나 야 ', score: 500, stars: 2);
      final b = await s.board(3, myScore: 500);
      expect(b.mine, 2);
      expect(b.total, 3);
      expect(b.top.map((e) => e.name), ['일등', '나 야', '삼등']);
      expect(b.top.map((e) => e.me), [false, true, false]);

      final again = RankService(client: client, apiKey: 'k');
      await again.load();
      expect(again.name, '나 야');
      expect(again.submittedDay, 3);
      // 이미 올린 날에 다시 올려도 오류 없이 지나간다.
      await again.submit(day: 3, name: '나 야', score: 999, stars: 3);
      expect(docs['me']!['score']['integerValue'], '500');
      expect(calls.where((c) => c.endsWith(':signUp')).length, 1);

      // 신고하면 서버에 남고, 이 기기에서는 다시 켜도 숨겨져 있다.
      await again.report(3, b.top.first);
      expect(reports, ['3_a_me']);
      final later = RankService(client: client, apiKey: 'k');
      await later.load();
      expect((await later.board(3)).top.map((e) => e.hidden),
          [true, false, false]);

      // 내 기록 삭제: 내 점수만 사라지고 계정도 잊는다.
      expect(later.hasAccount, isTrue);
      await later.deleteMine();
      expect(docs.keys, ['a', 'b']);
      expect(calls.last, endsWith('accounts:delete'));
      final gone = RankService(client: client, apiKey: 'k');
      await gone.load();
      expect((gone.name, gone.submittedDay, gone.hasAccount), (null, 0, false));
    });
  });
}
