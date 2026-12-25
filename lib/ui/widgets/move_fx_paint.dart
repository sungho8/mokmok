part of 'board_view.dart';

/// 라이벌 차례로 넘어간 뒤에도 잔상이 사라질 때까지 이어지는 시간 (ms).
const _fxTail = 700;

/// [at]부터 [len]ms 동안 0 → 1.
double _span(double ms, num at, num len) => ((ms - at) / len).clamp(0.0, 1.0);

/// 새 줄의 빛이 뻗은 정도.
double _sweep(double ms) => _span(ms, MoveFx.impact + 20, 260);

/// 돌이 부서질 때 판이 흔들리는 거리.
Offset _shake(MoveFx fx, double ms) {
  if (fx.struck.isEmpty) return Offset.zero;
  final p = _span(ms, MoveFx.impact + 60, 280);
  if (p <= 0 || p >= 1) return Offset.zero;
  return Offset(sin(ms / 14) * 5, cos(ms / 11) * 4) * (1 - p);
}

const _goldInk = Color(0xFFB45309);
const _relicColor = Color(0xFFA855F7);

/// 줄이 지나갈 때 차례로 튀고, 뒤집히는 돌은 라이벌 색에서 내 색으로 넘어간다.
class _FxStone extends StatelessWidget {
  const _FxStone(
      {required this.anim,
      required this.fx,
      required this.cell,
      required this.size,
      required this.child});
  final AnimationController anim;
  final MoveFx? fx;
  final int cell;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: anim,
        child: child,
        builder: (_, stone) {
          final f = fx;
          var dy = 0.0, sx = 1.0;
          var face = stone!;
          if (f != null && anim.isAnimating) {
            final ms = anim.value * (f.endAt + _fxTail);
            for (final l in f.lines) {
              final k = l.line.cells.indexOf(cell);
              if (k < 0) continue;
              final p = _span(ms, MoveFx.impact + 40 + k * 60, 240);
              dy = min(dy, -size * 0.17 * sin(p * pi));
            }
            if (f.flipped.contains(cell)) {
              final p = _span(ms, MoveFx.impact + 60, 320);
              sx = max(0.04, cos(p * pi).abs());
              if (p < 0.5) {
                face = StoneView(
                    kind: StoneKind.basic, size: size * 0.85, rival: true);
              }
            } else if (f.popped.contains(cell)) {
              sx = 1 + 0.2 * sin(_span(ms, MoveFx.impact, 300) * pi);
            }
          }
          return Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(scaleX: sx, child: face),
          );
        },
      );
}

/// 돌 밑: 부서지기 직전의 돌, 다음에 이을 칸, 막힌 라이벌 줄.
class _MoveUnder extends CustomPainter {
  _MoveUnder(
      {required this.board,
      required this.geo,
      required this.fx,
      required this.ms});
  final Board board;
  final _Geo geo;
  final MoveFx fx;
  final double ms;

  @override
  void paint(Canvas canvas, Size size) {
    final s = geo.cell;
    if (ms < MoveFx.impact + 60) {
      fx.struck.forEach((i, mine) {
        if (board.cells[i] != Cell.empty) return;
        canvas.drawCircle(
            geo.center(board, i),
            s * BoardView.stoneRatio(board) / 2,
            Paint()..color = mine ? C.primary : C.rival);
      });
    }
    final cell = fx.cell;
    if (cell == null || ms < MoveFx.impact) return;
    final c = geo.center(board, cell);

    if (fx.setup.isNotEmpty) {
      final p = Curves.easeOutCubic.transform(_span(ms, MoveFx.impact, 260));
      final a = 1 - _span(ms, 800, 250);
      for (final i in fx.setup) {
        final e = geo.center(board, i);
        final d = e - c;
        _dashes(canvas, c, c + d * p, const Color(0xFF10B981), s * 0.08, a);
        final pop = Curves.easeOutBack.transform(_span(ms, 310, 200));
        canvas.drawCircle(e, s * 0.3 * pop,
            Paint()..color = C.primarySoft.withValues(alpha: a));
        canvas.drawCircle(
            e,
            s * 0.3 * pop,
            Paint()
              ..color = C.primary.withValues(alpha: a)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
    }

    if (fx.blocked.isNotEmpty) {
      // 라이벌이 이으려던 줄이 드러났다가 내 돌에 부딪혀 양쪽으로 끊어진다.
      final p = _span(ms, MoveFx.impact, 620);
      final a = p < 0.45 ? 1.0 : 1 - (p - 0.45) / 0.55;
      final back = Curves.easeOutCubic.transform(_span(p, 0.3, 0.5));
      final at = fx.blocked.indexOf(cell);
      // 판 끝을 넘어 이어지는 줄은 내 돌 옆 칸까지만 긋는다.
      Offset? reach(int step) {
        Offset? out;
        var prev = cell;
        for (var k = at + step; k >= 0 && k < fx.blocked.length; k += step) {
          final i = fx.blocked[k];
          if ((board.xOf(i) - board.xOf(prev)).abs() > 1 ||
              (board.yOf(i) - board.yOf(prev)).abs() > 1) {
            break;
          }
          out = geo.center(board, i);
          prev = i;
        }
        return out;
      }

      for (final e in [reach(-1), reach(1)].nonNulls) {
        final u = (e - c) / (e - c).distance;
        final fall = Offset(0, s * 0.25 * back);
        _dashes(canvas, c + u * s * (0.4 + 0.35 * back) + fall * 0.3, e + fall,
            const Color(0xFFEA580C), s * 0.16, a);
      }
    }
  }

  void _dashes(
      Canvas canvas, Offset a, Offset b, Color color, double w, double alpha) {
    final d = b - a, len = d.distance;
    if (len < 1 || alpha <= 0) return;
    final p = Paint()
      ..color = color.withValues(alpha: alpha)
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final u = d / len, gap = max(6.0, w * 2.4);
    for (var x = 0.0; x < len; x += gap) {
      canvas.drawLine(a + u * x, a + u * min(len, x + gap * 0.4), p);
    }
  }

  @override
  bool shouldRepaint(covariant _MoveUnder old) => true;
}

/// 돌 위: 터짐·숫자·유물 → 합계로 날아가는 점수.
/// 말 대신 크기로 말한다. 큰 줄일수록 고리·별·숫자가 커지고 판 둘레까지 빛난다.
class _MoveOver extends CustomPainter {
  _MoveOver(
      {required this.board,
      required this.geo,
      required this.fx,
      required this.ms,
      required this.scoreAt});
  final Board board;
  final _Geo geo;
  final MoveFx fx;
  final double ms;
  final Offset scoreAt;

  double get _s => geo.cell;

  @override
  void paint(Canvas canvas, Size size) {
    if (ms < MoveFx.impact) return;
    for (final i in fx.struck.keys) {
      _strike(
          canvas, geo.center(board, i), fx.struck[i]! ? C.primary : C.rival);
    }
    for (final i in {...fx.popped, ...fx.flipped}) {
      _ring(canvas, geo.center(board, i), MoveFx.impact + 60, 1,
          board.gold.contains(i) ? C.gold : C.primary, 8);
    }
    if (fx.blocked.isNotEmpty) {
      _ring(canvas, geo.center(board, fx.cell!), MoveFx.impact, 1.1,
          const Color(0xFF0EA5E9), 6);
    }

    final main = fx.lines.isEmpty ? null : fx.lines.first;
    if (main != null) {
      final h = heatFor(main.plain);
      if (h.index >= Heat.high.index) _glow(canvas, size, h);
      for (final l in fx.lines.take(3)) {
        _lineBurst(canvas, l);
      }
    }
    final at = _numberAt(size, main);
    if (main != null) {
      for (final l in fx.lines.skip(1).take(2)) {
        _sideNumber(canvas, l, size);
      }
      _stones(canvas, at);
    }
    _relics(canvas, size, at);
    _number(canvas, at, main);
  }

  /// 가장 큰 숫자가 뜨는 자리. 줄 위, 맨 윗줄이면 줄 아래.
  Offset _numberAt(Size size, LineResult? main) {
    final Offset c;
    if (main != null) {
      final (a, b) = _ends(board, geo, main);
      c = Offset.lerp(a, b, 0.5)!;
    } else if (fx.struck.isNotEmpty) {
      c = geo.center(board, fx.struck.keys.first);
    } else if (fx.cell != null) {
      c = geo.center(board, fx.cell!);
    } else {
      c = size.center(Offset.zero);
    }
    final y = c.dy - _s * 0.95 < _s * 0.4 ? c.dy + _s * 0.95 : c.dy - _s * 0.95;
    return Offset(c.dx.clamp(_s, size.width - _s), y);
  }

  void _number(Canvas canvas, Offset at, LineResult? main) {
    final leave = fx.arriveAt - 170;
    if (ms < leave) {
      if (main == null) return _plainGain(canvas, at);
      if (ms < MoveFx.numberAt) return;
      var value = fx.baseTotal, since = MoveFx.numberAt;
      if (ms >= fx.stoneAt) {
        value = fx.stoneTotal;
        if (value != fx.baseTotal) since = fx.stoneAt;
      }
      for (var k = 0; k < fx.steps.length; k++) {
        final total = fx.steps[k].total;
        if (total == null || ms < fx.stepAt(k)) continue;
        value = total;
        since = fx.stepAt(k);
      }
      final h = heatFor(value ~/ main.scale);
      final pop =
          1 + 0.45 * (1 - Curves.easeOut.transform(_span(ms, since, 200)));
      _text(canvas, '$value', at, _s * (0.5 + 0.14 * h.index), _goldInk,
          scale: pop);
      return;
    }
    // 합계로 날아간다.
    final p = _span(ms, leave, 170);
    if (fx.gain == 0 || p >= 1) return;
    final to = Offset.lerp(at, scoreAt, p * p)! - Offset(0, 24 * sin(p * pi));
    _text(canvas, _signed(fx.gain), to, _s * (0.6 - 0.2 * p),
        fx.gain > 0 ? _goldInk : C.rivalInk);
  }

  /// 줄 없이 오른(내린) 점수.
  void _plainGain(Canvas canvas, Offset at) {
    if (fx.gain == 0 || ms < MoveFx.impact + 60) return;
    _text(canvas, _signed(fx.gain), at, _s * 0.5,
        fx.gain > 0 ? _goldInk : C.rivalInk,
        scale:
            Curves.easeOutBack.transform(_span(ms, MoveFx.impact + 60, 180)));
  }

  /// 함께 생긴 다른 줄의 점수: 둔 자리에서 먼 끝에.
  void _sideNumber(Canvas canvas, LineResult l, Size size) {
    final a = 1 - _span(ms, fx.arriveAt - 170, 170);
    if (ms < MoveFx.numberAt || a <= 0) return;
    final (p, q) = _ends(board, geo, l);
    final c = fx.cell == null ? p : geo.center(board, fx.cell!);
    final end = (p - c).distance > (q - c).distance ? p : q;
    _text(
        canvas,
        '${l.total}',
        Offset(end.dx.clamp(_s * 0.4, size.width - _s * 0.4),
            max(_s * 0.3, end.dy - _s * 0.5)),
        _s * 0.4,
        _goldInk,
        alpha: a,
        scale: Curves.easeOutBack.transform(_span(ms, MoveFx.numberAt, 180)));
  }

  /// 이번 수로 효과가 바뀐 특수 돌의 점수가 줄 숫자로 빨려 든다.
  void _stones(Canvas canvas, Offset at) {
    fx.stones.forEach((i, v) {
      final from = geo.center(board, i) + Offset(0, _s * 0.45);
      final p = _span(ms, fx.stoneAt - 170, 170);
      if (ms < MoveFx.impact + 100 || p >= 1) return;
      _text(canvas, _signed(v), Offset.lerp(from, at, p * p)!, _s * 0.36,
          v > 0 ? C.primaryInk : C.rivalInk,
          scale: Curves.easeOutBack
              .transform(_span(ms, MoveFx.impact + 100, 180)));
    });
  }

  /// 점수를 키운 유물만 판 아래 테두리에 떠올라 차례로 튀고, 빛이 숫자에 꽂힌다.
  void _relics(Canvas canvas, Size size, Offset at) {
    if (fx.steps.isEmpty) return;
    final a = _span(ms, MoveFx.numberAt - 120, 140) *
        (1 - _span(ms, fx.arriveAt - 60, 160));
    if (a <= 0) return;
    // 이름까지 넣어 보고, 넘치면 값만, 그래도 넘치면 아이콘만.
    late List<TextPainter> labels;
    late double w;
    const icon = 16.0, padH = 8.0, gap = 5.0;
    for (final level in const [0, 1, 2]) {
      labels = [
        for (final e in fx.steps)
          _layout(
              switch (level) {
                0 => '${relicDefs[e.relic]!.name} ${e.text}',
                1 => e.text,
                _ => '',
              },
              12.5,
              Colors.white)
      ];
      w = labels.fold(-gap, (s, l) => s + l.width + icon + padH * 2 + 3 + gap);
      if (w <= size.width) break;
    }
    var x = (size.width - w) / 2;
    final y = size.height + 1;
    for (var k = 0; k < fx.steps.length; k++) {
      final l = labels[k];
      final cw = l.width + icon + padH * 2 + 3;
      final center = Offset(x + cw / 2, y);
      x += cw + gap;
      final hit = fx.stepAt(k);
      final p = _span(ms, hit - 190, 300);
      canvas.save();
      canvas.translate(center.dx, center.dy - 9 * sin(p * pi));
      canvas.scale(1 + 0.14 * sin(p * pi));
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: cw, height: 27),
              const Radius.circular(9)),
          Paint()
            ..color = (p > 0 ? _relicColor : const Color(0xFF7E22CE))
                .withValues(alpha: a));
      final g = _icon(relicIcon(fx.steps[k].relic), icon, a);
      g.paint(canvas, Offset(-cw / 2 + padH, -g.height / 2));
      if (l.width > 0) {
        final t = _layout((l.text as TextSpan).text!, 12.5,
            Colors.white.withValues(alpha: a));
        t.paint(canvas, Offset(-cw / 2 + padH + icon + 3, -t.height / 2));
      }
      canvas.restore();
      // 줄을 키운 유물은 줄 숫자로, 보너스 유물은 합계로.
      final q = _span(ms, hit - 150, 150);
      if (q > 0 && q < 1) {
        final to = fx.steps[k].total == null ? scoreAt : at;
        for (var j = 0; j < 4; j++) {
          final r = (q - j * 0.07).clamp(0.0, 1.0);
          canvas.drawCircle(Offset.lerp(center, to, r * r)!, 7.0 - j * 1.5,
              Paint()..color = _relicColor.withValues(alpha: 1 - j * 0.22));
        }
      }
    }
  }

  void _lineBurst(Canvas canvas, LineResult l) {
    final (a, b) = _ends(board, geo, l);
    final c = Offset.lerp(a, b, 0.5)!;
    final h = heatFor(l.plain);
    // 빛이 다 지나가면 줄 전체가 한 번 번쩍.
    final f = _span(ms, MoveFx.impact + 260, 260);
    if (f > 0 && f < 1) {
      canvas.drawLine(
          a,
          b,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.75 * (1 - f))
            ..strokeWidth = _s * 0.5
            ..strokeCap = StrokeCap.round);
    }
    _ring(
        canvas,
        c,
        MoveFx.impact + 260,
        1.3 + 0.55 * h.index,
        h.index >= Heat.high.index ? C.gold : const Color(0xFFF59E0B),
        10 + h.index * 8);
    // 큰 줄은 유물까지 다 붙은 순간 한 번 더 터진다.
    if (h.index >= Heat.high.index &&
        fx.steps.isNotEmpty &&
        identical(l, fx.lines.first)) {
      _ring(canvas, c, fx.stepAt(fx.steps.length - 1), 2.2 + 0.4 * h.index,
          C.gold, 26);
    }
  }

  /// 15점 이상: 판 둘레가 금빛으로 빛난다. 40점 이상은 빛살까지.
  void _glow(Canvas canvas, Size size, Heat h) {
    final from = fx.steps.isEmpty ? fx.stoneAt : fx.stepAt(fx.steps.length - 1);
    final p = _span(ms, from, 650);
    if (p <= 0 || p >= 1) return;
    final a = sin(sqrt(p) * pi);
    final box = RRect.fromRectAndRadius(
        (Offset.zero & size).inflate(2), const Radius.circular(18));
    for (final (w, k) in const [(14.0, 0.25), (8.0, 0.45), (4.0, 0.95)]) {
      canvas.drawRRect(
          box,
          Paint()
            ..color = C.gold.withValues(alpha: a * k)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * (h == Heat.epic ? 1.4 : 1));
    }
    if (h != Heat.epic) return;
    final (s, e) = _ends(board, geo, fx.lines.first);
    final c = Offset.lerp(s, e, 0.5)!;
    canvas.save();
    canvas.clipRRect(box);
    for (var k = 0; k < 12; k++) {
      final ang = k * pi / 6 + p * 0.5;
      final far = size.width * 1.5;
      canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy)
            ..lineTo(c.dx + cos(ang) * far, c.dy + sin(ang) * far)
            ..lineTo(c.dx + cos(ang + 0.2) * far, c.dy + sin(ang + 0.2) * far)
            ..close(),
          Paint()..color = C.gold.withValues(alpha: a * 0.28));
    }
    canvas.restore();
  }

  void _strike(Canvas canvas, Offset c, Color color) {
    final p = _span(ms, MoveFx.impact + 60, 620);
    if (p <= 0 || p >= 1) return;
    if (p < 0.25) {
      canvas.drawCircle(c, _s * 0.7 * (1 - p),
          Paint()..color = const Color(0xFFFFF7ED).withValues(alpha: 1 - p));
    }
    _ring(canvas, c, MoveFx.impact + 60, 1.7, color, 16);
  }

  void _ring(
      Canvas canvas, Offset c, int from, double power, Color color, int n) {
    final p = _span(ms, from, 620);
    if (p <= 0 || p >= 1) return;
    final e = Curves.easeOutCubic.transform(p), fade = 1 - p;
    canvas.drawCircle(
        c,
        _s * (0.35 + 0.9 * power * e),
        Paint()
          ..color = color.withValues(alpha: 0.8 * fade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = _s * 0.13 * fade + 1);
    final rng = Random(from + n + c.dx.round());
    for (var k = 0; k < n; k++) {
      final ang = rng.nextDouble() * pi * 2;
      final far = _s * (0.6 + rng.nextDouble() * 0.9) * power * e;
      final at =
          c + Offset(cos(ang), sin(ang)) * far + Offset(0, _s * 0.4 * p * p);
      final r = _s * (0.06 + rng.nextDouble() * 0.06) * (1 - p * 0.5);
      final paint = Paint()..color = color.withValues(alpha: fade);
      k.isEven
          ? canvas.drawCircle(at, r, paint)
          : canvas.drawPath(_starPath(at, r * 2), paint);
    }
  }

  String _signed(int v) => v > 0 ? '+$v' : '−${-v}';

  TextPainter _layout(String s, double size, Color color, {Paint? stroke}) =>
      TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontFamily: 'Pretendard',
                fontWeight: FontWeight.w800,
                fontSize: size,
                height: 1,
                color: stroke == null ? color : null,
                foreground: stroke,
                fontFeatures: tabular)),
        textDirection: TextDirection.ltr,
      )..layout();

  TextPainter _icon(IconData i, double size, double alpha) => TextPainter(
        text: TextSpan(
            text: String.fromCharCode(i.codePoint),
            style: TextStyle(
                fontFamily: i.fontFamily,
                package: i.fontPackage,
                fontSize: size,
                height: 1,
                color: Colors.white.withValues(alpha: alpha))),
        textDirection: TextDirection.ltr,
      )..layout();

  /// 흰 테두리를 두른 숫자.
  void _text(Canvas canvas, String s, Offset c, double size, Color color,
      {double scale = 1, double alpha = 1}) {
    final fs = max(14.0, size);
    final o = _layout(s, fs, color,
        stroke: Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = fs * 0.22
          ..strokeJoin = StrokeJoin.round);
    final f = _layout(s, fs, color.withValues(alpha: alpha));
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    o.paint(canvas, Offset(-o.width / 2, -o.height / 2));
    f.paint(canvas, Offset(-f.width / 2, -f.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MoveOver old) => true;
}
