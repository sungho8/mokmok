import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/play_log.dart';
import 'package:mokmok/services/rank_service.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 플레이 기록: 한 판을 두면 남는지, 시간을 맞게 재는지, 동의한 것만 보내는지.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    GameController.pace = 0;
    SharedPreferences.setMockInitialValues({'tutorialDone': true});
  });
  tearDown(() => GameController.pace = 1);

  var ms = 0;
  final day = DateTime(2026, 12, 26, 12);
  DateTime now() => day.add(Duration(milliseconds: ms));

  /// 보낸 문서를 [docs]에 쌓는 가짜 서버.
  final docs = <String, Map<String, dynamic>>{};
  var status = 200;
  var signUps = 0;
  final client = MockClient((r) async {
    http.Response ok(Object o) => http.Response(jsonEncode(o), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});
    if (r.url.path.endsWith(':signUp')) {
      signUps++;
      return ok({
        'idToken': 'T',
        'refreshToken': 'R',
        'localId': 'me',
        'expiresIn': '3600'
      });
    }
    if (status != 200) return http.Response('{}', status);
    if (r.method == 'DELETE') {
      docs.remove(r.url.pathSegments.last);
      return ok({});
    }
    expect(r.headers['Authorization'], 'Bearer T');
    if (r.url.path.endsWith(':runQuery')) {
      return ok([
        for (final e in docs.entries)
          {
            'document': {'name': 'x/plays/${e.key}', 'fields': e.value}
          }
      ]);
    }
    expect(r.method, 'PATCH');
    docs[r.url.pathSegments.last] = jsonDecode(r.body)['fields'];
    return ok({});
  });

  PlayLog make({String key = ''}) => PlayLog(
      server: RankService(client: client, apiKey: key),
      now: now,
      clock: () => ms);

  setUp(() {
    ms = 0;
    docs.clear();
    status = 200;
    signUps = 0;
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 30));

  /// 아무 데나 [moves]수 (또는 판이 끝날 때까지) 둔다. 한 수에 5초.
  Future<void> play(GameController c, {int moves = 999}) async {
    for (var n = 0; c.screen == Screen.game && n < moves;) {
      if (c.relicOffer != null) {
        c.pickRelic(c.relicOffer!.first);
        continue;
      }
      final s = c.stage!;
      ms += 5000;
      final i = s.board.empties.firstWhere((i) => c.run!.canPlace(s, i));
      await c.tapCell(i);
      if (!s.inMultiPlacement) n++;
    }
  }

  test('한 판을 마치면 시간·점수·다음 행동이 남고 다시 켜도 있다', () async {
    final log = make();
    final c = GameController(await Progress.load(), now: now, plays: log);
    c.startStage(0);
    ms += 60000; // 시작 화면에 머문 시간은 판 시간이 아니다
    c.beginStage();
    await play(c);
    expect(c.screen, Screen.settlement);
    final played = ms - 60000;
    ms += 9000;
    log.settled(skipped: true);
    ms += 4000;
    log.settled(skipped: false); // 다시 보기는 세지 않는다
    c.goHome();
    await settle();

    final again = make();
    await again.load();
    final r = again.records.single;
    expect(r.end, PlayEnd.done);
    expect((r.mode, r.stage, r.target), ('stage', 1, c.stage!.target));
    expect((r.score, r.stars), (c.result!.total, c.lastStars));
    expect(r.playMs, played);
    expect(r.turns, greaterThan(10));
    expect((r.settleMs, r.settle, r.next), (9000, 'skip', 'home'));
  });

  test('앱을 내려 둔 시간은 빼고, 라이벌 차례는 따로 센다', () {
    final log = make()..begin(mode: 'stage', stage: 1, target: 150);
    ms += 3000;
    log.hide();
    ms += 100000;
    log.show();
    ms += 2000;
    log.rival(true);
    ms += 700;
    log.rival(false);
    ms += 300;
    log.turn(1);
    expect(log.records.single.playMs, 6000);
    expect(log.records.single.rivalMs, 700);
  });

  test('나가면 그만둔 판, 앱을 닫으면 열린 채로 남는다', () async {
    final log = make();
    final c = GameController(await Progress.load(), now: now, plays: log);
    c.startStage(0);
    c.beginStage();
    await play(c, moves: 3);
    c.goHome();
    expect(log.records.single.end, PlayEnd.quit);
    expect(log.records.single.turns, 3);
    c.startStage(0);
    c.beginStage();
    // 쌍돌이 나오면 한 수에 두 번 눌러서 시간이 더 흐른다.
    final start = ms;
    await play(c, moves: 2);
    await settle();
    final again = make();
    await again.load();
    expect(again.records.last.end, PlayEnd.open);
    expect(again.records.last.playMs, ms - start);
  });

  test('두다 만 오늘의 판을 이으면 같은 기록에 더한다', () async {
    final a = GameController(await Progress.load(), now: now, plays: make());
    a.openDaily();
    a.beginStage();
    await play(a, moves: 3);
    await settle();
    final log = make();
    await log.load();
    ms += 3600000;
    final b = GameController(await Progress.load(), now: now, plays: log);
    b.openDaily();
    await settle();
    await play(b, moves: 2);
    final r = log.records.single;
    expect((r.mode, r.turns, r.playMs), ('daily', 5, ms - 3600000));
  });

  test('테스트로 연 판은 남기지 않는다', () async {
    final log = make();
    final c = GameController(await Progress.load(), plays: log)
      ..testMode = true;
    c.startStage(4);
    c.beginStage();
    await play(c, moves: 2);
    c.goHome();
    expect(log.records, isEmpty);
  });

  group('보내기', () {
    void game(PlayLog log) {
      log.begin(mode: 'stage', stage: 1, target: 150);
      ms += 1000;
      log.finish(score: -3, stars: 0);
      log.leave('home');
      ms += 1000;
    }

    test('동의하기 전과 거절한 뒤에는 아무것도 보내지 않는다', () async {
      final log = make(key: 'k');
      expect(log.shouldAsk, isTrue);
      game(log);
      await settle();
      await log.setConsent(false);
      game(log);
      await settle();
      expect(log.shouldAsk, isFalse);
      expect(signUps, 0);
      expect(docs, isEmpty);
      // 나중에 켜면 그 뒤의 판만 보낸다.
      await log.setConsent(true);
      game(log);
      await settle();
      expect(docs.length, 1);
      expect(docs.keys.single, 'me_${log.records.last.at}');
    });

    test('동의하면 앞서 둔 판까지 보내고 판마다 문서 하나', () async {
      final log = make(key: 'k');
      game(log);
      await log.setConsent(true);
      game(log);
      await settle();
      expect(docs.length, 2);
      expect(signUps, 1);
      for (final d in docs.values) {
        expect(d['end'], {'stringValue': 'done'});
        expect(d['next'], {'stringValue': 'home'});
        expect(d['score'], {'integerValue': '-3'});
        expect(d['uid'], {'stringValue': 'me'});
      }
      expect(log.records.any((r) => r.dirty), isFalse);
      final all = await log.everyone();
      expect(all.map((r) => (r.uid, r.score, r.end)).toSet(),
          {('me', -3, PlayEnd.done)});
    });

    test('보낸 기록을 지우면 서버에서 사라지고 더 보내지 않는다', () async {
      final log = make(key: 'k');
      await log.setConsent(true);
      game(log);
      game(log);
      await settle();
      expect(docs.length, 2);
      await log.deleteSent();
      game(log);
      await settle();
      expect(docs, isEmpty);
      expect(log.consent, isFalse);
      expect(log.records.length, 3);
    });

    test('실패하면 다음에 켤 때 다시 보낸다', () async {
      status = 503;
      final log = make(key: 'k');
      await log.setConsent(true);
      game(log);
      await settle();
      expect(docs, isEmpty);
      status = 200;
      await make(key: 'k').load();
      await settle();
      expect(docs.length, 1);
    });
  });

  test('요약', () {
    const min = 60000;
    PlayRecord rec(int at, PlayEnd end, {int play = 0, String uid = 'a'}) =>
        PlayRecord(at: at, mode: 'stage', stage: 1, target: 1, uid: uid)
          ..end = end
          ..playMs = play
          ..seen = at + play
          ..doneAt = end == PlayEnd.done ? at + play : 0;
    final s = PlayStats([
      rec(1, PlayEnd.done, play: 2 * min), // 1분 뒤 한 판 더
      rec(3 * min, PlayEnd.done, play: 4 * min), // 다음 판은 한참 뒤
      rec(60 * min, PlayEnd.quit, play: min),
      rec(8 * min, PlayEnd.open, uid: 'b'), // 닫고 안 돌아옴
      rec(95 * min, PlayEnd.done, play: 3 * min), // 방금 끝나서 아직 모름
      rec(99 * min, PlayEnd.open, uid: 'c'), // 두는 중
    ], now: 100 * min);
    expect((s.games, s.unfinished), (5, 2));
    expect(s.medianMs, 3 * min);
    expect((s.again, s.againOf), (1, 2));
    expect(PlayStats([], now: 0).medianMs, isNull);
  });

  group('화면', () {
    setUpAll(() async {
      final f = FontLoader('Pretendard');
      for (final w in ['Regular', 'Bold', 'ExtraBold']) {
        f.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
      }
      await f.load();
    });

    Future<GameController> pump(WidgetTester t, PlayLog log) async {
      t.view.physicalSize = const Size(360, 560);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = GameController(await Progress.load(), now: now, plays: log);
      await t.pumpWidget(MokMokApp(controller: c));
      await t.pump(const Duration(milliseconds: 500));
      return c;
    }

    testWidgets('처음 켜면 묻고, 답하면 다시 묻지 않는다', (t) async {
      final log = make(key: 'k');
      final c = await pump(t, log);
      await t.tap(find.text('안 보낼래요'));
      await t.pump(const Duration(milliseconds: 500));
      expect(log.consent, isFalse);
      c.openPlays();
      await t.pump(const Duration(milliseconds: 500));
      c.goHome();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('안 보낼래요'), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('내 기록에서 들어가 방금 둔 판을 본다', (t) async {
      final log = make()..begin(mode: 'stage', stage: 7, target: 320);
      ms += 192000;
      log
        ..finish(score: 400, stars: 1)
        ..settled(skipped: false)
        ..leave('home');
      final c = await pump(t, log);
      await t.tap(find.byIcon(Icons.workspace_premium_rounded).first);
      await t.pump(const Duration(milliseconds: 500));
      await t.ensureVisible(find.text('플레이 기록 보기'));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('플레이 기록 보기'));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.screen, Screen.plays);
      expect(find.text('3분 12초'), findsWidgets);
      expect(find.textContaining('스테이지 7 · 400 / 320'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('권한이 없으면 등록할 번호를 보여 준다', (t) async {
      status = 403;
      final log = make(key: 'k')..consent = false;
      final c = GameController(await Progress.load(), now: now, plays: log)
        ..playsAdmin = true
        ..screen = Screen.plays;
      await t.pumpWidget(MokMokApp(controller: c));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('me'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });
}
