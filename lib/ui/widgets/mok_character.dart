import 'dart:math';

import 'package:flutter/material.dart';

/// 표정.
enum MokMood { happy, joy, worry, sad, angry }

/// 몸 색 한 벌. 위에서 빛을 받는 바둑돌이라 밝은 쪽 → 어두운 쪽 → 옆면 순서.
class MokSkin {
  const MokSkin(this.light, this.base, this.dark, this.rim, this.cheek);
  final Color light;
  final Color base;
  final Color dark;
  final Color rim;
  final Color cheek;

  /// 나 (목목이).
  static const me = MokSkin(Color(0xFF8CF2C6), Color(0xFF3BD79F),
      Color(0xFF17AD7B), Color(0xFF0B7A57), Color(0xFFFFA9B4));

  /// 라이벌.
  static const rival = MokSkin(Color(0xFFFFC48A), Color(0xFFFB923C),
      Color(0xFFE56B16), Color(0xFFA8430A), Color(0xFFF2542D));

  /// 아직 잠긴 라이벌.
  static const locked = MokSkin(Color(0xFFE9EDF3), Color(0xFFCBD2DD),
      Color(0xFFAFB8C6), Color(0xFF8792A3), Color(0xFFB4BDCB));
}

/// 급수마다 다른 머리띠 색 (18급 흰 띠 → 1급 검은 띠).
Color bandColorFor(int rank) => switch (rank) {
      >= 16 => const Color(0xFFFFFFFF),
      >= 13 => const Color(0xFFFFD84D),
      >= 10 => const Color(0xFFFF9F43),
      >= 7 => const Color(0xFF4FA8FF),
      >= 4 => const Color(0xFFB079FF),
      >= 2 => const Color(0xFFFF5D6C),
      _ => const Color(0xFF1F2937),
    };

/// 목목이: 납작하고 통통한 바둑돌. 100×100 좌표로 그리고 크기에 맞춰 늘린다.
class MokPainter extends CustomPainter {
  const MokPainter({
    this.skin = MokSkin.me,
    this.mood = MokMood.happy,
    this.band,
    this.blink = false,
    this.squash = 0,
    this.sway = 0,
    this.look = Offset.zero,
    this.shadow = true,
  });

  final MokSkin skin;
  final MokMood mood;

  /// 머리띠 색 (null 이면 없음).
  final Color? band;
  final bool blink;

  /// 눌림(+)·늘어남(−). 착지와 점프에 쓴다. -1..1.
  final double squash;

  /// 머리띠 꼬리 흔들림 0..1 주기.
  final double sway;

  /// 눈동자가 보는 쪽. -1..1.
  final Offset look;
  final bool shadow;

  static const _ink = Color(0xFF16233A);
  static const _w = 45.0, _h = 38.0; // 몸 반지름

  @override
  bool shouldRepaint(MokPainter o) =>
      o.skin != skin ||
      o.mood != mood ||
      o.band != band ||
      o.blink != blink ||
      o.squash != squash ||
      o.sway != sway ||
      o.look != look ||
      o.shadow != shadow;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    if (shadow) {
      canvas.drawOval(
          Rect.fromCenter(
              center: const Offset(50, 94),
              width: 66 + 12 * squash,
              height: 10),
          Paint()..color = const Color(0x2E0B3B2C));
    }
    // 발밑을 기준으로 눌렸다 늘어난다.
    canvas.translate(50, 92);
    canvas.scale(1 + 0.12 * squash, 1 - 0.14 * squash);
    canvas.translate(0, -_h - 4);

    if (band != null) _tails(canvas);
    _feet(canvas);
    _body(canvas);
    if (band != null) _bandStrip(canvas);
    _face(canvas);
    _gloss(canvas);
    canvas.restore();
  }

  Rect get _oval =>
      Rect.fromCenter(center: Offset.zero, width: _w * 2, height: _h * 2);

  /// 앞에서 본 바둑돌: 타원보다 어깨가 살짝 넓은 모양.
  Path get _shape {
    final p = Path();
    const n = 2.35;
    for (var k = 0; k <= 72; k++) {
      final a = k / 72 * 2 * pi;
      final c = cos(a), s = sin(a);
      final x = _w * c.sign * pow(c.abs(), 2 / n);
      final y = _h * s.sign * pow(s.abs(), 2 / n);
      k == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    return p..close();
  }

  void _feet(Canvas canvas) {
    final paint = Paint()..color = skin.rim;
    for (final s in const [-1.0, 1.0]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(17 * s, _h + 0.5), width: 19, height: 10),
          paint);
    }
  }

  void _body(Canvas canvas) {
    final shape = _shape;
    // 옆면(아래로 조금 내려온 진한 테두리) → 윗면.
    canvas.drawPath(shape.shift(const Offset(0, 3)), Paint()..color = skin.rim);
    canvas.drawPath(
        shape,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.6),
            radius: 1.15,
            colors: [skin.light, skin.base, skin.dark],
            stops: const [0, 0.52, 1],
          ).createShader(_oval));
    // 아래쪽 반사광
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(4, _h + 4), width: 62, height: 18),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.20)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.restore();
  }

  /// 왼쪽 위 반짝임. 띠 위에도 살짝 걸친다.
  void _gloss(Canvas canvas) {
    canvas.save();
    canvas.translate(-23, -27.5);
    canvas.rotate(-0.42);
    canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 20, height: 7.5),
        Paint()..color = Colors.white.withValues(alpha: 0.72));
    canvas.restore();
    canvas.drawCircle(const Offset(-37, -17.5), 2.4,
        Paint()..color = Colors.white.withValues(alpha: 0.6));
  }

  Color get _bandDark => Color.lerp(band, const Color(0xFF26324A), 0.28)!;

  Path get _bandPath => Path()
    ..moveTo(-46, -15)
    ..quadraticBezierTo(0, -31, 46, -15)
    ..lineTo(47, -5.5)
    ..quadraticBezierTo(0, -21, -47, -5.5)
    ..close();

  void _bandStrip(Canvas canvas) {
    canvas.save();
    canvas.clipPath(_shape);
    canvas.drawPath(_bandPath.shift(const Offset(0, 1.8)),
        Paint()..color = skin.rim.withValues(alpha: 0.35));
    canvas.drawPath(_bandPath, Paint()..color = band!);
    canvas.restore();
    // 매듭
    canvas.drawCircle(const Offset(43, -11), 5.2, Paint()..color = _bandDark);
    canvas.drawCircle(const Offset(42.4, -11.8), 4, Paint()..color = band!);
  }

  void _tails(Canvas canvas) {
    final w = sin(sway * 2 * pi) * 3.2;
    void tail(double dx, double dy, Color c) => canvas.drawPath(
        Path()
          ..moveTo(41, -14)
          ..quadraticBezierTo(
              50 + dx * 0.4, -16 + dy * 0.2 + w, 52 + dx, dy + w)
          ..lineTo(48 + dx, dy + 6.5 + w)
          ..quadraticBezierTo(46 + dx * 0.3, -9 + dy * 0.3, 41, -7)
          ..close(),
        Paint()..color = c);
    tail(0, 5, _bandDark);
    tail(4, -5, band!);
  }

  void _face(Canvas canvas) {
    final angry = mood == MokMood.angry;
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;

    for (final s in const [-1.0, 1.0]) {
      final e = Offset(16.5 * s, 4.5);
      if (blink) {
        canvas.drawArc(
            Rect.fromCenter(center: e.translate(0, -1), width: 12, height: 8),
            0.25,
            pi - 0.5,
            false,
            line);
      } else if (mood == MokMood.joy) {
        // 웃는 눈 ^^
        canvas.drawArc(
            Rect.fromCenter(center: e.translate(0, 3), width: 13.5, height: 13),
            pi + 0.25,
            pi - 0.5,
            false,
            line);
      } else {
        _eye(canvas, e, s, angry);
      }
      if (mood == MokMood.worry || mood == MokMood.sad) {
        canvas.drawLine(e.translate(-5.0 * s, -12.5),
            e.translate(5.5 * s, -8.8), line..strokeWidth = 2.6);
        line.strokeWidth = 3.4;
      }
      if (angry) {
        canvas.drawLine(e.translate(-7.0 * s, -8.5), e.translate(8 * s, -13.5),
            line..strokeWidth = 4.2);
        line.strokeWidth = 3.4;
      } else {
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(29.5 * s, 14), width: 12, height: 7.5),
            Paint()
              ..color = skin.cheek.withValues(alpha: 0.85)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2));
      }
    }
    _mouth(canvas, line);
    if (mood == MokMood.sad) {
      canvas.drawPath(
          Path()
            ..moveTo(24, 10)
            ..quadraticBezierTo(29, 18, 24, 20)
            ..quadraticBezierTo(19, 18, 24, 10)
            ..close(),
          Paint()..color = const Color(0xFF7CC8FF));
    }
  }

  void _eye(Canvas canvas, Offset e, double s, bool angry) {
    const w = 12.5, h = 16.5;
    canvas.save();
    if (angry) {
      // 위 눈꺼풀이 비스듬히 덮는다.
      canvas.clipPath(Path()
        ..moveTo(e.dx - 12, e.dy + (s > 0 ? -2.5 : -7.5))
        ..lineTo(e.dx + 12, e.dy + (s > 0 ? -7.5 : -2.5))
        ..lineTo(e.dx + 12, e.dy + 12)
        ..lineTo(e.dx - 12, e.dy + 12)
        ..close());
    }
    canvas.drawOval(
        Rect.fromCenter(center: e, width: w, height: h), Paint()..color = _ink);
    final d = Offset(look.dx * 1.6, look.dy * 1.6);
    // 큰 빛 + 작은 빛: 눈이 살아 보이는 핵심.
    canvas.drawCircle(
        e + const Offset(-1.9, -3.6) + d, 3.1, Paint()..color = Colors.white);
    canvas.drawCircle(e + const Offset(2.4, 3.8) + d, 1.5,
        Paint()..color = Colors.white.withValues(alpha: 0.85));
    canvas.restore();
  }

  void _mouth(Canvas canvas, Paint line) {
    switch (mood) {
      case MokMood.happy:
        canvas.drawArc(
            Rect.fromCenter(
                center: const Offset(0, 11.5), width: 12, height: 9),
            0.2,
            pi - 0.4,
            false,
            line..strokeWidth = 3);
      case MokMood.joy:
        final m = Path()
          ..moveTo(-9, 10.5)
          ..quadraticBezierTo(0, 13, 9, 10.5)
          ..quadraticBezierTo(8.5, 24, 0, 24)
          ..quadraticBezierTo(-8.5, 24, -9, 10.5)
          ..close();
        canvas.drawPath(m, Paint()..color = const Color(0xFF7A1F3D));
        canvas.save();
        canvas.clipPath(m);
        canvas.drawOval(
            Rect.fromCenter(center: const Offset(0, 23), width: 13, height: 9),
            Paint()..color = const Color(0xFFFF7C93));
        canvas.restore();
      case MokMood.worry:
        canvas.drawPath(
            Path()
              ..moveTo(-6, 15)
              ..quadraticBezierTo(-3, 11.5, 0, 14.5)
              ..quadraticBezierTo(3, 17.5, 6, 14),
            line..strokeWidth = 3);
      case MokMood.sad:
        canvas.drawArc(
            Rect.fromCenter(center: const Offset(0, 19), width: 13, height: 10),
            pi + 0.3,
            pi - 0.6,
            false,
            line..strokeWidth = 3);
      case MokMood.angry:
        canvas.drawArc(
            Rect.fromCenter(center: const Offset(0, 20), width: 17, height: 10),
            pi + 0.25,
            pi - 0.5,
            false,
            line..strokeWidth = 3.2);
        canvas.drawPath(
            Path()
              ..moveTo(3, 15.2)
              ..lineTo(5.4, 20)
              ..lineTo(7.8, 16.6)
              ..close(),
            Paint()..color = Colors.white);
    }
  }
}

/// 가만히 있어도 숨 쉬고 눈을 깜빡이는 목목이.
class MokBuddy extends StatefulWidget {
  const MokBuddy({
    super.key,
    this.size = 72,
    this.mood = MokMood.happy,
    this.skin = MokSkin.me,
    this.band = Colors.white,
    this.look = Offset.zero,
    this.shadow = true,
  });
  final double size;
  final MokMood mood;
  final MokSkin skin;
  final Color? band;
  final Offset look;
  final bool shadow;

  @override
  State<MokBuddy> createState() => _MokBuddyState();
}

class _MokBuddyState extends State<MokBuddy>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2800))
    ..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _t,
        builder: (_, __) => CustomPaint(
          size: Size.square(widget.size),
          painter: MokPainter(
            skin: widget.skin,
            mood: widget.mood,
            band: widget.band,
            look: widget.look,
            shadow: widget.shadow,
            blink: _t.value > 0.95,
            squash: 0.22 * sin(_t.value * 2 * pi),
            sway: _t.value,
          ),
        ),
      );
}
