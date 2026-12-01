import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/stones.dart';
import '../theme.dart';

/// 돌 아이콘. 모양 = 발동 줄, 가운데 = 효과, 배지 = 조건.
class StoneView extends StatelessWidget {
  const StoneView({
    super.key,
    required this.kind,
    this.size = 32,
    this.rival = false,
    this.cut = C.cell,
  });

  final StoneKind kind;
  final double size;
  final bool rival;

  /// 겹친 원·배지 테두리에 쓰는 바탕색.
  final Color cut;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _StonePainter(stoneDefs[kind]!, rival, cut),
      ),
    );
  }
}

class _StonePainter extends CustomPainter {
  _StonePainter(this.def, this.rival, this.cut);
  final StoneDef def;
  final bool rival;
  final Color cut;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final fill = Paint()..color = rival ? C.rival : C.primary;
    final center = Offset(s / 2, s / 2);

    if (rival) {
      canvas.drawCircle(center, s / 2, fill);
      return;
    }

    switch (def.shape) {
      case StoneShape.circle:
        canvas.drawCircle(center, s / 2, fill);
      case StoneShape.square:
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(0, 0, s, s), Radius.circular(s * 0.2)),
            fill);
      case StoneShape.triangle:
        final p = Path()
          ..moveTo(s * 0.5, s * 0.03)
          ..lineTo(s * 0.98, s * 0.93)
          ..lineTo(s * 0.02, s * 0.93)
          ..close();
        canvas.drawPath(p, fill);
      case StoneShape.pentagon:
        final p = Path()
          ..moveTo(s * 0.5, s * 0.02)
          ..lineTo(s * 0.98, s * 0.37)
          ..lineTo(s * 0.80, s * 0.96)
          ..lineTo(s * 0.20, s * 0.96)
          ..lineTo(s * 0.02, s * 0.37)
          ..close();
        canvas.drawPath(p, fill);
      case StoneShape.multi:
        final d = s * 0.66;
        final edge = Paint()
          ..color = cut
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.5, s * 0.05);
        for (final o in [Offset(d / 2, s / 2), Offset(s - d / 2, s / 2)]) {
          canvas.drawCircle(o, d / 2, fill);
          canvas.drawCircle(o, d / 2, edge);
        }
        return;
    }

    if (def.bombIcon) _bomb(canvas, s);

    final label = def.label;
    if (label != null) {
      final scaleBase = switch (def.shape) {
        StoneShape.triangle => 0.30,
        StoneShape.pentagon => 0.34,
        _ => 0.40,
      };
      final fs = s * (label.length >= 3 ? scaleBase * 0.78 : scaleBase);
      final tp = TextPainter(
        text: TextSpan(
            text: label,
            style: TextStyle(
                fontFamily: 'Pretendard',
                fontWeight: FontWeight.w800,
                fontSize: fs,
                height: 1,
                letterSpacing: -0.4,
                color: C.onPrimary)),
        textDirection: TextDirection.ltr,
      )..layout();
      final dy = switch (def.shape) {
        StoneShape.triangle => s * 0.13,
        StoneShape.pentagon => s * 0.04,
        _ => 0.0,
      };
      tp.paint(canvas, Offset((s - tp.width) / 2, (s - tp.height) / 2 + dy));
    }

    if (def.badge != StoneBadge.none) _badge(canvas, s);
  }

  void _bomb(Canvas canvas, double s) {
    final k = Paint()..color = C.onPrimary;
    final u = s / 24;
    canvas.drawCircle(Offset(10.5 * u, 14 * u), 6.6 * u, k);
    canvas.save();
    canvas.translate(15.2 * u, 7.4 * u);
    canvas.rotate(pi / 4);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset.zero, width: 4.2 * u, height: 3.8 * u),
            Radius.circular(u)),
        k);
    canvas.restore();
    final fuse = Paint()
      ..color = C.onPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * u
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
        Path()
          ..moveTo(17 * u, 5.8 * u)
          ..quadraticBezierTo(19 * u, 3 * u, 21 * u, 4 * u),
        fuse);
    canvas.drawCircle(Offset(21.4 * u, 3.6 * u), 1.4 * u, k);
    canvas.drawCircle(
        Offset(8 * u, 11.6 * u), 1.6 * u, Paint()..color = C.primary);
  }

  void _badge(Canvas canvas, double s) {
    final r = s * 0.23;
    final c = Offset(s - r + s * 0.12, r - s * 0.12);
    canvas.drawCircle(c, r + max(1.5, s * 0.05), Paint()..color = cut);
    canvas.drawCircle(c, r, Paint()..color = C.onPrimary);
    switch (def.badge) {
      case StoneBadge.rival:
        canvas.drawCircle(c, r * 0.5, Paint()..color = C.rival);
      case StoneBadge.sibling:
        final ring = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, r * 0.18);
        canvas.drawCircle(c.translate(-r * 0.24, 0), r * 0.36, ring);
        canvas.drawCircle(c.translate(r * 0.24, 0), r * 0.36, ring);
      case StoneBadge.none:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _StonePainter old) =>
      old.def != def || old.rival != rival || old.cut != cut;
}

/// 등급 점 (색 + 개수).
class TierDots extends StatelessWidget {
  const TierDots(this.tier, {super.key});
  final int tier;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < tier; i++)
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(right: 3),
            decoration:
                BoxDecoration(color: C.tier[tier], shape: BoxShape.circle),
          ),
      ],
    );
  }
}
