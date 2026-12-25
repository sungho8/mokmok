import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/services/play_log.dart';
import 'package:mokmok/services/rank_service.dart';
import 'package:mokmok/ui/theme.dart';
import 'package:mokmok/ui/widgets/app_info.dart';

class _Plays extends PlayLog {
  bool deleted = false;
  @override
  Future<void> deleteSent() async => deleted = true;
}

class _Rank extends RankService {
  _Rank() : super(apiKey: 'k');
  bool alive = true, broken = true;
  @override
  bool get hasAccount => alive;
  @override
  Future<void> deleteMine() async {
    if (broken) throw RankException(500);
    alive = false;
  }
}

void main() {
  testWidgets('서버 기록 삭제: 확인 → 실패하면 다시 시도 → 완료', (t) async {
    final rank = _Rank();
    final plays = PlayLog.I = _Plays();
    RankService.I = rank;
    addTearDown(() {
      RankService.I = RankService();
      PlayLog.I = PlayLog();
    });
    await t.pumpWidget(MaterialApp(
        theme: buildTheme(), home: const Scaffold(body: AppInfo())));
    expect(find.text('개인정보처리방침'), findsOneWidget);
    await t.tap(find.text('서버 기록 모두 삭제'));
    await t.pump();
    expect(rank.alive, isTrue); // 한 번 더 물어본다
    await t.tap(find.text('모두 삭제'));
    await t.pump();
    rank.broken = false;
    await t.tap(find.text('다시 시도'));
    await t.pump();
    expect(find.text('모두 지웠어요'), findsOneWidget);
    expect(rank.alive, isFalse);
    expect(plays.deleted, isTrue);
  });
}
