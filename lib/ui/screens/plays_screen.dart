import 'package:flutter/material.dart';

import '../../core/lang.dart';
import '../../game_controller.dart';
import '../../services/play_log.dart';
import '../../services/rank_service.dart';
import '../../services/sfx.dart';
import '../theme.dart';

/// 처음 한 번, 플레이 기록을 보내도 되는지 묻는다.
Future<void> askPlayConsent(BuildContext context, PlayLog log) async {
  final yes = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Text(L('플레이 기록을 보내 주실래요?', 'Share your play history?'),
          style: ts(18, w: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Text(
            L(
                '게임을 고치는 데 쓰려고 스테이지, 점수, 둔 수, 시작 시각과 판 시간, 정산을 건너뛰었는지, 끝난 뒤 누른 버튼을 개발자에게 보내요.\n\n'
                    '이름과 연락처는 보내지 않고 익명 번호로만 구분해요. 내 기록 > 플레이 기록에서 언제든 끌 수 있어요.',
                'To improve the game, we send the developer your stages, scores, move counts, start and play times, whether you skipped the scoring, and what you tapped afterwards.\n\n'
                    'No name or contact details, only an anonymous ID. You can turn this off anytime in My record > Play history.'),
            style: ts(14, w: FontWeight.w400, c: C.muted, h: 1.5)),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(L('안 보낼래요', 'No thanks'), style: ts(15, c: C.muted))),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(L('보내기', 'Share'),
                style: ts(15, w: FontWeight.w800, c: C.primaryInk))),
      ],
    ),
  );
  if (yes != null) await log.setConsent(yes);
}

String _time(int ms) {
  final s = (ms / 1000).round();
  return s < 60
      ? L('$s초', '${s}s')
      : L('${s ~/ 60}분 ${s % 60}초', '${s ~/ 60}m ${s % 60}s');
}

/// 플레이 기록: 요약 · 스테이지별 · 최근 판.
/// 보통은 이 기기의 기록만, 개발자용으로 열면 모두의 기록도 보여 준다.
class PlaysScreen extends StatefulWidget {
  const PlaysScreen({super.key, required this.c});
  final GameController c;

  @override
  State<PlaysScreen> createState() => _PlaysScreenState();
}

class _PlaysScreenState extends State<PlaysScreen> {
  PlayLog get log => widget.c.plays;

  late bool _everyone = widget.c.playsAdmin;
  List<PlayRecord>? _all;
  String? _error;

  /// 읽을 권한이 없을 때 등록할 내 익명 번호.
  String? _uid;

  @override
  void initState() {
    super.initState();
    if (_everyone) _load();
  }

  Future<void> _load() async {
    setState(() => _all = _error = _uid = null);
    if (!log.server.enabled) {
      setState(
          () => _error = L('서버 키 없이 빌드한 앱이에요.', 'Built without a server key.'));
      return;
    }
    try {
      final all = await log.everyone();
      if (mounted) setState(() => _all = all);
    } catch (e) {
      final denied = e is RankException && e.status == 403;
      final uid = denied ? await log.server.account() : null;
      if (!mounted) return;
      setState(() {
        _uid = uid;
        _error = denied
            ? L('볼 권한이 없어요. Firestore의 admins 컬렉션에 아래 번호로 문서를 만들고 다시 불러오세요.',
                'No access. Add a document with this ID to the admins collection in Firestore, then reload.')
            : L('기록을 못 불러왔어요.', "Couldn't load the history.");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _everyone ? _all : log.records.reversed.toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(children: [
          _iconButton(Icons.arrow_back_rounded, L('뒤로', 'Back'), () {
            Fx.I.play(Snd.tap);
            widget.c.goHome();
          }),
          const SizedBox(width: 12),
          Expanded(
              child: Text(L('플레이 기록', 'Play history'),
                  style: ts(22, w: FontWeight.w800))),
          if (_everyone)
            _iconButton(Icons.refresh_rounded, L('다시 불러오기', 'Reload'), _load),
        ]),
      ),
      if (widget.c.playsAdmin)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(L('모두', 'Everyone'))),
              ButtonSegment(
                  value: false, label: Text(L('이 기기', 'This device'))),
            ],
            selected: {_everyone},
            onSelectionChanged: (v) => setState(() => _everyone = v.first),
          ),
        ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (!_everyone && log.server.enabled) _consent(),
            if (_everyone && _error != null)
              ..._problem()
            else if (list == null)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(
                    L('아직 기록이 없어요. 한 판 두면 여기에 쌓여요.',
                        'Nothing yet. Play a game to see it here.'),
                    textAlign: TextAlign.center,
                    style: ts(15, w: FontWeight.w400, c: C.muted)),
              )
            else
              ..._report(list),
          ],
        ),
      ),
    ]);
  }

  Widget _iconButton(IconData icon, String label, VoidCallback onTap) =>
      Semantics(
        label: label,
        button: true,
        child: Material(
          color: C.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox.square(dimension: 44, child: Icon(icon, size: 21)),
          ),
        ),
      );

  bool _deleting = false;
  String? _deleteNote;

  Future<void> _deleteSent() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L('보낸 기록을 지울까요?', 'Delete shared history?'),
            style: ts(18, w: FontWeight.w800)),
        content: Text(
            L('서버에 있는 내 플레이 기록을 모두 지우고 보내기를 꺼요. 되돌릴 수 없어요.',
                'This removes all your play history from the server and stops sharing. It cannot be undone.'),
            style: ts(14, w: FontWeight.w400, c: C.muted, h: 1.5)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(L('취소', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(L('지우기', 'Delete'))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _deleting = true);
    String note;
    try {
      await log.deleteSent();
      note = L('보낸 기록을 지웠어요.', 'Shared history deleted.');
    } catch (_) {
      note = L('못 지웠어요. 잠시 뒤 다시 해 주세요.', "Couldn't delete. Try again soon.");
    }
    if (!mounted) return;
    setState(() {
      _deleting = false;
      _deleteNote = note;
    });
  }

  Widget _consent() => Material(
      type: MaterialType.transparency,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _shareSwitch(),
        if (log.consent != null)
          TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: _deleting ? null : _deleteSent,
              child: Text(
                  _deleteNote ?? L('보낸 기록 지우기', 'Delete shared history'),
                  style: ts(14, c: C.muted))),
      ]));

  Widget _shareSwitch() => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: log.consent == true,
        onChanged: (v) async {
          await log.setConsent(v);
          if (mounted) setState(() {});
        },
        title:
            Text(L('개발자에게 기록 보내기', 'Share with the developer'), style: ts(15)),
        subtitle: Text(
            L('이름 없이 익명 번호로만 보내요.', 'Sent with an anonymous ID only.'),
            style: ts(13, w: FontWeight.w400, c: C.muted)),
      );

  List<Widget> _problem() => [
        const SizedBox(height: 24),
        Text(_error!,
            textAlign: TextAlign.center,
            style: ts(15, w: FontWeight.w400, c: C.muted, h: 1.5)),
        if (_uid != null) ...[
          const SizedBox(height: 12),
          SelectableText(_uid!, textAlign: TextAlign.center, style: ts(16)),
        ],
      ];

  List<Widget> _report(List<PlayRecord> list) {
    final now = log.now;
    final s = PlayStats(list, now: now);
    String of(int n, int all) =>
        all == 0 ? '-' : '${(n * 100 / all).round()}% ($n/$all)';

    final byStage = <int, List<PlayRecord>>{};
    for (final r in list) {
      if (r.mode == 'stage') (byStage[r.stage] ??= []).add(r);
    }
    final stages = byStage.keys.toList()..sort();

    // 처음 온 순서대로 1번, 2번 …
    final people = <String, int>{};
    for (final r in list.reversed) {
      people.putIfAbsent(r.uid, () => people.length + 1);
    }

    return [
      if (_everyone)
        _row(L('사람', 'Players'), L('${people.length}명', '${people.length}')),
      _row(L('판 수', 'Games'), L('${s.games}판', '${s.games}')),
      _row(L('한 판 시간 (중앙값)', 'Game length (median)'),
          s.medianMs == null ? '-' : _time(s.medianMs!)),
      _row(L('내 수 (중앙값)', 'My moves (median)'),
          s.medianTurns == null ? '-' : '${s.medianTurns}'),
      _row(L('두다 만 판', 'Left unfinished'), of(s.unfinished, s.games)),
      _row(L('정산 건너뜀', 'Skipped scoring'), of(s.settleSkipped, s.settleSeen)),
      _row(L('10분 안에 한 판 더', 'Played again within 10 min'),
          of(s.again, s.againOf)),
      if (stages.isNotEmpty) ...[
        _head(L('스테이지별', 'By stage')),
        for (final n in stages) _stageRow(n, PlayStats(byStage[n]!, now: now)),
      ],
      _head(L('최근 판', 'Recent games')),
      for (final r in list.take(50))
        _game(r, _everyone ? people[r.uid] : null, now),
    ];
  }

  Widget _head(String s) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 6),
      child: Text(s, style: ts(17, w: FontWeight.w800)));

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: ts(15, w: FontWeight.w400, c: C.muted, h: 1.3))),
          const SizedBox(width: 10),
          Text(value, style: ts(16, w: FontWeight.w800)),
        ]),
      );

  Widget _stageRow(int n, PlayStats s) => _row(
      [
        L('스테이지 $n · ${s.games}판', 'Stage $n · ${s.games} games'),
        if (s.unfinished > 0)
          L('두다 맒 ${s.unfinished}', '${s.unfinished} unfinished'),
      ].join(' · '),
      s.medianMs == null ? '-' : _time(s.medianMs!));

  Widget _game(PlayRecord r, int? person, int now) {
    final d = DateTime.fromMillisecondsSinceEpoch(r.at);
    String two(int n) => '$n'.padLeft(2, '0');
    final title = switch (r.mode) {
      'daily' => L('오늘의 판 #${r.day}', 'Daily #${r.day}'),
      'practice' => L('연습 #${r.day}', 'Practice #${r.day}'),
      _ => L('스테이지 ${r.stage}', 'Stage ${r.stage}'),
    };
    final result = switch (r.end) {
      PlayEnd.done => '${r.score} / ${r.target} ${'★' * r.stars}',
      PlayEnd.quit => L('그만둠', 'Quit'),
      PlayEnd.open => now - r.seen > PlayStats.againMs
          ? L('두다가 닫음', 'Closed mid-game')
          : L('두는 중', 'Playing'),
    };
    final detail = [
      if (person != null) L('$person번', 'P$person'),
      '${d.month}/${d.day} ${two(d.hour)}:${two(d.minute)}',
      L('${r.turns}수', '${r.turns} moves'),
      L('라이벌 ${_time(r.rivalMs)}', 'rival ${_time(r.rivalMs)}'),
      if (r.settle.isNotEmpty)
        r.settle == 'skip'
            ? L('정산 ${_time(r.settleMs)}에 건너뜀',
                'skipped at ${_time(r.settleMs)}')
            : L('정산 ${_time(r.settleMs)}', 'scoring ${_time(r.settleMs)}'),
      if (r.next.isNotEmpty)
        switch (r.next) {
          'next' => L('다음 스테이지로', 'then next stage'),
          'retry' => L('다시 하기', 'then retry'),
          _ => L('홈으로', 'then home'),
        },
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration:
          const BoxDecoration(border: Border(top: BorderSide(color: C.border))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('$title · $result', style: ts(15))),
          const SizedBox(width: 8),
          Text(_time(r.playMs), style: ts(15, w: FontWeight.w800)),
        ]),
        const SizedBox(height: 3),
        Text(detail, style: ts(13, w: FontWeight.w400, c: C.muted, h: 1.4)),
      ]),
    );
  }
}
