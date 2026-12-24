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

const _glyphs = <StoneGlyph, IconData>{
  StoneGlyph.wall: Icons.fence_rounded,
  StoneGlyph.bridge: Icons.add_road_rounded,
  StoneGlyph.mask: Icons.visibility_off_rounded,
  StoneGlyph.flip: Icons.sync_rounded,
  StoneGlyph.shield: Icons.shield_rounded,
  StoneGlyph.magnet: Icons.call_merge_rounded,
  StoneGlyph.thief: Icons.back_hand_rounded,
  StoneGlyph.skull: Icons.dangerous_rounded,
  StoneGlyph.dice: Icons.casino_rounded,
  StoneGlyph.timer: Icons.timer_rounded,
  StoneGlyph.gift: Icons.card_giftcard_rounded,
  StoneGlyph.push: Icons.open_with_rounded,
  StoneGlyph.gear: Icons.settings_rounded,
  StoneGlyph.polish: Icons.diamond_rounded,
  StoneGlyph.meteor: Icons.local_fire_department_rounded,
};

const _ink = Color(0xFFFFFFFF);
const _red = Color(0xFFFB7185);

const _badges = <StoneBadge, (IconData, Color)>{
  StoneBadge.wall: (Icons.border_outer_rounded, _ink),
  StoneBadge.center: (Icons.filter_center_focus_rounded, _ink),
  StoneBadge.corner: (Icons.crop_free_rounded, _ink),
  StoneBadge.noRival: (Icons.block_rounded, C.rival),
  StoneBadge.balance: (Icons.balance_rounded, _ink),
  StoneBadge.full: (Icons.grid_view_rounded, _ink),
  StoneBadge.many: (Icons.groups_rounded, C.rival),
  StoneBadge.lines: (Icons.hub_rounded, _ink),
  StoneBadge.end: (Icons.last_page_rounded, _ink),
  StoneBadge.middle: (Icons.favorite_rounded, _red),
  StoneBadge.cross: (Icons.add_rounded, _ink),
  StoneBadge.one: (Icons.looks_one_rounded, _ink),
  StoneBadge.rainbow: (Icons.palette_rounded, Color(0xFFC4B5FD)),
  StoneBadge.star: (Icons.star_rounded, C.gold),
  StoneBadge.sparkle: (Icons.auto_awesome_rounded, C.gold),
  StoneBadge.early: (Icons.bolt_rounded, C.gold),
  StoneBadge.block: (Icons.do_not_disturb_on_rounded, C.rival),
  StoneBadge.snow: (Icons.ac_unit_rounded, Color(0xFF0EA5E9)),
  StoneBadge.lock: (Icons.lock_rounded, _ink),
  StoneBadge.behind: (Icons.trending_up_rounded, _red),
  StoneBadge.last: (Icons.flag_rounded, _ink),
  StoneBadge.chance: (Icons.question_mark_rounded, Color(0xFFC4B5FD)),
  StoneBadge.crack: (Icons.broken_image_rounded, Color(0xFFCBD5E1)),
  StoneBadge.sprout: (Icons.eco_rounded, Color(0xFF86EFAC)),
  StoneBadge.special: (Icons.favorite_rounded, Color(0xFFC4B5FD)),
  StoneBadge.mirror: (Icons.flip_rounded, _ink),
  StoneBadge.chain: (Icons.link_rounded, _ink),
  StoneBadge.relic: (Icons.diamond_rounded, Color(0xFFC4B5FD)),
  StoneBadge.fire: (Icons.local_fire_department_rounded, C.rival),
  StoneBadge.long: (Icons.straighten_rounded, _ink),
  StoneBadge.empty: (Icons.sync_disabled_rounded, _red),
  StoneBadge.dragon: (Icons.whatshot_rounded, C.gold),
};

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
      case StoneShape.multi3:
        final d = s * 0.56;
        final edge = Paint()
          ..color = cut
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.5, s * 0.05);
        for (final o in [
          Offset(d / 2, s - d / 2),
          Offset(s - d / 2, s - d / 2),
          Offset(s / 2, d / 2),
        ]) {
          canvas.drawCircle(o, d / 2, fill);
          canvas.drawCircle(o, d / 2, edge);
        }
        return;
    }

    if (def.dashed) _dashedRing(canvas, s);
    final glyph = _glyphs[def.glyph];
    if (def.glyph == StoneGlyph.bomb) {
      _bomb(canvas, s);
    } else if (glyph != null) {
      _icon(canvas, glyph, center, s * (def.dashed ? 0.46 : 0.56), C.onPrimary);
    }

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

  void _icon(Canvas canvas, IconData icon, Offset c, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              fontSize: size,
              height: 1,
              color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  /// 점선 테두리 = 빈칸이 아닌 곳에도 놓는 돌.
  void _dashedRing(Canvas canvas, double s) {
    final p = Paint()
      ..color = C.onPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.2, s * 0.05)
      ..strokeCap = StrokeCap.round;
    final rect =
        Rect.fromCircle(center: Offset(s / 2, s / 2), radius: s * 0.38);
    const n = 10;
    for (var k = 0; k < n; k++) {
      canvas.drawArc(rect, k * 2 * pi / n, pi / n * 0.9, false, p);
    }
  }

  void _badge(Canvas canvas, double s) {
    final r = s * 0.23;
    final c = Offset(s - r + s * 0.12, r - s * 0.12);
    canvas.drawCircle(c, r + max(1.5, s * 0.05), Paint()..color = cut);
    canvas.drawCircle(c, r, Paint()..color = C.onPrimary);
    switch (def.badge) {
      case StoneBadge.rival:
        canvas.drawCircle(c, r * 0.5, Paint()..color = C.rival);
      case StoneBadge.mine:
        canvas.drawCircle(c, r * 0.5, Paint()..color = C.primary);
      case StoneBadge.sibling:
        final ring = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, r * 0.18);
        canvas.drawCircle(c.translate(-r * 0.24, 0), r * 0.36, ring);
        canvas.drawCircle(c.translate(r * 0.24, 0), r * 0.36, ring);
      case StoneBadge.none:
        break;
      default:
        final (icon, color) = _badges[def.badge]!;
        _icon(canvas, icon, c, r * 1.45, color);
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
