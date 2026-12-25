import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/daily.dart';
import '../../core/lang.dart';
import '../../game_controller.dart';
import '../../services/rank_service.dart';
import '../../services/sfx.dart';
import '../../services/share_service.dart';
import '../../services/storage.dart';
import '../theme.dart';
import 'app_info.dart';
import 'common.dart';
import 'mok_character.dart';

/// 별 세 칸.
class StarRow extends StatelessWidget {
  const StarRow(this.n, {super.key, this.size = 18, this.off});
  final int n;
  final double size;
  final Color? off;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var k = 0; k < 3; k++)
          Icon(Icons.star_rounded,
              size: size, color: k < n ? C.gold : off ?? C.border),
      ]);
}

/// 공유 버튼 줄. 누르면 보낼 그림을 먼저 보여 준다.
class DailyShareRow extends StatelessWidget {
  const DailyShareRow({super.key, required this.progress, required this.day});
  final Progress progress;
  final int day;

  @override
  Widget build(BuildContext context) => BigButton(
        label: L('결과 공유하기', 'Share result'),
        icon: Icons.ios_share_rounded,
        onTap: () {
          Fx.I.play(Snd.tap);
          showDialog<void>(
              context: context, builder: (_) => _ShareDialog(progress));
        },
      );
}

class _ShareDialog extends StatefulWidget {
  const _ShareDialog(this.p);
  final Progress p;

  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  final _card = GlobalKey();
  String? _note;

  Future<void> _do(Future<ShareOutcome> f) async {
    final r = await f;
    if (!mounted) return;
    setState(() => _note = switch (r) {
          ShareOutcome.shared => null,
          ShareOutcome.copied =>
            L('복사했어요. 원하는 곳에 붙여넣으세요', 'Copied. Paste it anywhere'),
          ShareOutcome.failed => L('공유하지 못했어요', 'Could not share'),
        });
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            RepaintBoundary(key: _card, child: ShareCard(widget.p)),
            const SizedBox(height: 14),
            SizedBox(
              width: 312,
              child: Column(children: [
                BigButton(
                    label: L('공유하기', 'Share'),
                    icon: Icons.ios_share_rounded,
                    height: 52,
                    onTap: () => _do(shareDaily(widget.p, _card))),
                const SizedBox(height: 8),
                TextButton(
                    onPressed: () => _do(copyDaily(widget.p)),
                    child: Text(_note ?? L('글로 복사하기', 'Copy as text'),
                        textAlign: TextAlign.center,
                        style: ts(14, c: Colors.white))),
              ]),
            ),
          ]),
        ),
      );
}

/// 보내는 그림 (312 × 약 420).
class ShareCard extends StatelessWidget {
  const ShareCard(this.p, {super.key});
  final Progress p;

  @override
  Widget build(BuildContext context) {
    final d = DailyPuzzle.dateOf(p.dailyDay);
    return Container(
      width: 312,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFD9F7E3), Color(0xFF9BE3B9)]),
      ),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Text(L('목목', 'MokMok'),
              style:
                  ts(26, w: FontWeight.w800, h: 1, c: const Color(0xFF14663F))),
          const Spacer(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(L('오늘의 판 #${p.dailyDay}', 'Daily #${p.dailyDay}'),
                style: ts(15, w: FontWeight.w800, c: const Color(0xFF14663F))),
            Text('${d.year}.${d.month}.${d.day}',
                style: ts(12, w: FontWeight.w400, c: const Color(0xFF2B7A55))),
          ]),
        ]),
        const SizedBox(height: 14),
        MiniBoard(p.dailyBoard, p.dailyBoardWidth, size: 196),
        const SizedBox(height: 4),
        Row(children: [
          CustomPaint(
              size: const Size.square(92),
              painter: MokPainter(
                  band: bandColorFor(p.rank),
                  mood: p.dailyStars >= 2
                      ? MokMood.joy
                      : p.dailyStars == 1
                          ? MokMood.happy
                          : MokMood.worry)),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StarRow(p.dailyStars, size: 26, off: const Color(0x5514663F)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${p.dailyScore}',
                    style: ts(46,
                            w: FontWeight.w800,
                            h: 1.05,
                            c: const Color(0xFF0E3B27))
                        .copyWith(letterSpacing: -1)),
              ),
              if (p.dailyStreak >= 2)
                Text(L('${p.dailyStreak}일 연속', '${p.dailyStreak}-day streak'),
                    style: ts(14, c: const Color(0xFF14663F))),
            ]),
          ),
        ]),
        const SizedBox(height: 6),
        Text(kPlayUrl.replaceFirst('https://', ''),
            style: ts(12, w: FontWeight.w400, c: const Color(0xFF2B7A55))),
      ]),
    );
  }
}

/// 끝난 판을 작은 점으로.
class MiniBoard extends StatelessWidget {
  const MiniBoard(this.code, this.width, {super.key, this.size = 160});
  final String code;
  final int width;
  final double size;

  @override
  Widget build(BuildContext context) {
    final rows = width == 0 ? 0 : code.length ~/ width;
    if (rows == 0) return SizedBox.square(dimension: size);
    return Container(
      width: size,
      height: size * rows / width,
      padding: EdgeInsets.all(size * 0.035),
      decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(size * 0.08)),
      child: CustomPaint(painter: _MiniPainter(code, width)),
    );
  }
}

class _MiniPainter extends CustomPainter {
  const _MiniPainter(this.code, this.w);
  final String code;
  final int w;

  @override
  void paint(Canvas canvas, Size s) {
    final u = s.width / w;
    for (var i = 0; i < code.length; i++) {
      final c = Offset((i % w + 0.5) * u, (i ~/ w + 0.5) * u);
      switch (code[i]) {
        case 'M':
          canvas.drawCircle(c, u * 0.48, Paint()..color = C.gold);
          canvas.drawCircle(c, u * 0.34, Paint()..color = C.primary);
        case 'm':
          canvas.drawCircle(c, u * 0.42, Paint()..color = C.primary);
        case 'r':
          canvas.drawCircle(c, u * 0.42, Paint()..color = C.rival);
        case 'x':
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCircle(center: c, radius: u * 0.38),
                  Radius.circular(u * 0.12)),
              Paint()..color = const Color(0xFFB6BCC8));
      }
    }
  }

  @override
  bool shouldRepaint(_MiniPainter o) => o.code != code;
}

/// 오늘의 판 랭킹: 닉네임을 정해 올리면 등수와 상위 목록이 보인다.
class RankPanel extends StatefulWidget {
  const RankPanel(
      {super.key,
      required this.day,
      required this.score,
      required this.stars,
      this.dark = false});
  final int day;
  final int score;
  final int stars;
  final bool dark;

  @override
  State<RankPanel> createState() => _RankPanelState();
}

class _RankPanelState extends State<RankPanel> {
  final RankService s = RankService.I;
  late final _name = TextEditingController(text: s.name ?? '');
  RankBoard? _board;
  bool _busy = false;
  bool _failed = false;
  String? _hint;

  Color get _fg => widget.dark ? Colors.white : C.text;
  Color get _soft => widget.dark ? const Color(0xFFCBD5E1) : C.muted;
  Color get _bg =>
      widget.dark ? Colors.white.withValues(alpha: 0.06) : C.surface;

  @override
  void initState() {
    super.initState();
    if (s.enabled) _start();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// 한 번 참여한 사람은 다음부터 저절로 올라간다.
  Future<void> _start() => s.name != null && s.submittedDay != widget.day
      ? _submit(s.name!)
      : _load();

  Future<void> _guard(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await f();
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _load() => _guard(
      () async => _board = await s.board(widget.day, myScore: widget.score));

  Future<void> _submit(String name) => _guard(() async {
        await s.submit(
            day: widget.day,
            name: name,
            score: widget.score,
            stars: widget.stars);
        _board = await s.board(widget.day, myScore: widget.score);
      });

  /// 신고하거나 숨긴 뒤 순위표를 다시 그린다. 신고가 실패해도 숨기기는 남는다.
  Future<void> _moderate(RankEntry e, bool report) => _guard(() async {
        await (report ? s.report(widget.day, e) : s.hide(e));
        _board = await s.board(widget.day, myScore: widget.score);
      });

  void _join() {
    final bad = RankService.checkName(_name.text);
    setState(() => _hint = switch (bad) {
          null => null,
          NameProblem.length => L('2~10글자로 적어 주세요', 'Use 2–10 characters'),
          NameProblem.letters =>
            L('글자와 숫자만 쓸 수 있어요', 'Letters and numbers only'),
          NameProblem.word =>
            L('쓸 수 없는 말이 들어 있어요', 'Please choose another name'),
        });
    if (bad != null) return;
    FocusScope.of(context).unfocus();
    _submit(_name.text);
  }

  @override
  Widget build(BuildContext context) {
    if (!s.enabled) return const SizedBox.shrink();
    final b = _board;
    final joined = s.submittedDay == widget.day;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration:
          BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text(L('오늘의 랭킹', "Today's ranking"),
              style: ts(15, w: FontWeight.w800, c: _fg)),
          const Spacer(),
          if (b?.mine != null)
            Text(L('${b!.total}명 중 ${b.mine}등', '#${b.mine} of ${b.total}'),
                style: ts(14, w: FontWeight.w800, c: C.gold))
          else if (b != null)
            Text(L('${b.total}명 참여', '${b.total} players'),
                style: ts(13, w: FontWeight.w400, c: _soft)),
        ]),
        const SizedBox(height: 10),
        if (_busy)
          const Center(
              child: Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 3))))
        else if (_failed)
          Row(children: [
            Expanded(
                child: Text(L('랭킹에 연결하지 못했어요', 'Could not reach the ranking'),
                    style: ts(14, w: FontWeight.w400, c: _soft))),
            TextButton(onPressed: _start, child: Text(L('다시 시도', 'Retry'))),
          ])
        else ...[
          if (!joined) ..._joinForm(),
          if (b != null && b.top.isEmpty)
            Text(L('아직 아무도 없어요. 첫 번째가 되어 보세요!', 'No one yet. Be the first!'),
                style: ts(14, w: FontWeight.w400, c: _soft)),
          if (b != null)
            for (final (i, e) in b.top.take(10).indexed) _row(i + 1, e),
        ],
      ]),
    );
  }

  List<Widget> _joinForm() => [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _name,
              maxLength: 10,
              style: ts(16, c: _fg),
              cursorColor: C.primary,
              onSubmitted: (_) => _join(),
              decoration: InputDecoration(
                counterText: '',
                isDense: true,
                hintText: L('닉네임', 'Nickname'),
                hintStyle: ts(16, w: FontWeight.w400, c: _soft),
                filled: true,
                fillColor: widget.dark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
              width: 92,
              child:
                  BigButton(label: L('올리기', 'Join'), height: 46, onTap: _join)),
        ]),
        const SizedBox(height: 6),
        Text(
            _hint ??
                L('닉네임·점수·별이 모두에게 공개돼요. 다음부터는 저절로 올라가요.',
                    'Your nickname, score and stars become public. Later scores are posted automatically.'),
            style: ts(12,
                w: FontWeight.w400,
                h: 1.4,
                c: _hint == null ? _soft : C.rival)),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero, minimumSize: const Size(44, 36)),
              onPressed: () => openPage(kPrivacyUrl),
              child: Text(L('개인정보처리방침', 'Privacy policy'),
                  style: ts(12, c: _soft)
                      .copyWith(decoration: TextDecoration.underline))),
        ),
        const SizedBox(height: 4),
      ];

  Widget _row(int n, RankEntry e) => Container(
        margin: const EdgeInsets.only(bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
            color: e.me ? C.primary.withValues(alpha: 0.18) : null,
            borderRadius: BorderRadius.circular(9)),
        child: Row(children: [
          SizedBox(
              width: 28,
              child: Text('$n',
                  style:
                      ts(15, w: FontWeight.w800, c: n <= 3 ? C.gold : _soft))),
          Expanded(
              child: Text(e.hidden ? L('숨긴 닉네임', 'Hidden name') : e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(15, c: e.hidden ? _soft : _fg))),
          StarRow(e.stars,
              size: 14,
              off: widget.dark ? Colors.white24 : const Color(0xFFD1D5DB)),
          const SizedBox(width: 10),
          Text('${e.score}', style: ts(15, w: FontWeight.w800, c: _fg)),
          // 내 줄과 이미 숨긴 줄에는 메뉴가 없다 (자리는 비워 숫자를 맞춘다).
          SizedBox(
            width: 32,
            height: 24,
            child: e.me || e.hidden
                ? null
                : PopupMenuButton<bool>(
                    tooltip: L('신고·숨기기', 'Report or hide'),
                    padding: EdgeInsets.zero,
                    icon: Icon(Icons.more_vert_rounded, size: 18, color: _soft),
                    onSelected: (report) => _moderate(e, report),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                          value: true, child: Text(L('닉네임 신고', 'Report name'))),
                      PopupMenuItem(
                          value: false,
                          child: Text(L('이 사용자 숨기기', 'Hide this player'))),
                    ],
                  ),
          ),
        ]),
      );
}

/// 홈 아래쪽 '오늘의 판' 카드.
class DailyCard extends StatelessWidget {
  const DailyCard({super.key, required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = c.progress;
    final done = c.dailyDone;
    final streak = p.streakOn(c.today);
    final sub = done
        ? L('${p.dailyScore}점', '${p.dailyScore} pts')
        : c.dailyStarted
            ? L('두다 만 판이 있어요', 'Pick up where you left off')
            : L('모두 같은 판 · 하루 한 번', 'Same board for everyone, once a day');
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x33111827), offset: Offset(0, 4))
        ],
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: const Color(0xFFFFF3D6),
              borderRadius: BorderRadius.circular(13)),
          child: const Icon(Icons.today_rounded,
              size: 26, color: Color(0xFFD97706)),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(L('오늘의 판 #${c.today}', 'Daily #${c.today}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(16, w: FontWeight.w800)),
                  ),
                  if (streak >= 2) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.local_fire_department_rounded,
                        size: 16, color: C.rival),
                    Text('$streak', style: ts(13, c: C.rivalInk)),
                  ],
                ]),
                const SizedBox(height: 1),
                Row(children: [
                  Flexible(
                    child: Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13, w: FontWeight.w400, c: C.muted)),
                  ),
                  if (done) ...[
                    const SizedBox(width: 6),
                    StarRow(p.dailyStars, size: 15),
                  ],
                ]),
              ]),
        ),
        const SizedBox(width: 8),
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: done ? C.surface : C.gold,
              borderRadius: BorderRadius.circular(13)),
          child: Text(
              done
                  ? L('결과', 'Result')
                  : c.dailyStarted
                      ? L('이어서', 'Resume')
                      : L('도전', 'Play'),
              style: ts(15, w: FontWeight.w800)),
        ),
      ]),
    );
  }
}

/// 이미 끝낸 날 카드를 누르면: 결과 · 공유 · 랭킹 · 다음 판까지.
Future<void> showDailyResult(BuildContext context, GameController c) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.bg,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 480),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => _DailyResult(c),
    );

class _DailyResult extends StatefulWidget {
  const _DailyResult(this.c);
  final GameController c;

  @override
  State<_DailyResult> createState() => _DailyResultState();
}

class _DailyResultState extends State<_DailyResult> {
  late final Timer _tick =
      Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c, p = c.progress;
    final left = c.untilNextDaily;
    final h = left.inHours, m = left.inMinutes % 60;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 22, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                MiniBoard(p.dailyBoard, p.dailyBoardWidth, size: 104),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(L('오늘의 판 #${p.dailyDay}', 'Daily #${p.dailyDay}'),
                            style: ts(14, c: C.muted)),
                        Text('${p.dailyScore}',
                            style: ts(40, w: FontWeight.w800, h: 1.1)),
                        StarRow(p.dailyStars, size: 24),
                        const SizedBox(height: 2),
                        Text(
                            L('${p.dailyStreak}일 연속 · 최고 ${p.dailyMaxStreak}일',
                                '${p.dailyStreak}-day streak · best ${p.dailyMaxStreak}'),
                            style: ts(13, w: FontWeight.w400, c: C.muted)),
                      ]),
                ),
              ]),
              const SizedBox(height: 16),
              DailyShareRow(progress: p, day: p.dailyDay),
              const SizedBox(height: 12),
              RankPanel(
                  day: p.dailyDay, score: p.dailyScore, stars: p.dailyStars),
              const SizedBox(height: 12),
              Text(L('다음 판까지 $h시간 $m분', 'Next board in ${h}h ${m}m'),
                  textAlign: TextAlign.center,
                  style: ts(14, w: FontWeight.w400, c: C.muted)),
              TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    c.startDaily();
                  },
                  child: Text(L('연습으로 다시 두기', 'Play again for practice'),
                      style: ts(14, c: C.primaryInk))),
            ]),
      ),
    );
  }
}
