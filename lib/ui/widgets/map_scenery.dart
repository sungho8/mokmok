import 'dart:math';

import 'package:flutter/material.dart';

import 'stage_map.dart';

/// 지역마다 하나씩 서 있는 큰 그림 (풍차, 등대, 성 …).
/// 바닥 가운데가 (0,0)이고 폭 ±70, 높이 120 안에 그린다.
void paintLandmark(Canvas c, ZoneKind kind) => switch (kind) {
      ZoneKind.meadow => _windmill(c),
      ZoneKind.forest => _treeHouse(c),
      ZoneKind.lake => _lighthouse(c),
      ZoneKind.autumn => _cabin(c),
      ZoneKind.sunset => _pyramids(c),
      ZoneKind.night => _observatory(c),
      ZoneKind.cloud => _skyCastle(c),
      ZoneKind.coral => _clam(c),
      ZoneKind.ice => _igloo(c),
      ZoneKind.lava => _keep(c),
    };

Paint _f(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _poly(Canvas c, List<Offset> p, Color col) =>
    c.drawPath(Path()..addPolygon(p, true), _f(col));

void _box(
  Canvas c,
  double l,
  double t,
  double w,
  double h,
  Color col, [
  double r = 0,
]) =>
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r)),
      _f(col),
    );

/// 바닥 그림자.
void groundShadow(Canvas c, double w, {double y = 2, double alpha = 0.16}) =>
    c.drawOval(
      Rect.fromCenter(center: Offset(0, y), width: w, height: w * 0.24),
      _f(const Color(0xFF0B2B3A).withValues(alpha: alpha)),
    );

/// 둥근 문.
void _door(Canvas c, double x, double w, double h, Color col) => c.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(x - w / 2, -h, w, h),
        topLeft: Radius.circular(w / 2),
        topRight: Radius.circular(w / 2),
      ),
      _f(col),
    );

void _windmill(Canvas c) {
  groundShadow(c, 104);
  _poly(
      c,
      const [
        Offset(-27, 0),
        Offset(-17, -72),
        Offset(17, -72),
        Offset(27, 0),
      ],
      const Color(0xFFFFF8E7));
  // 오른쪽 그늘과 벽돌.
  _poly(
      c,
      const [
        Offset(6, 0),
        Offset(5, -72),
        Offset(17, -72),
        Offset(27, 0),
      ],
      const Color(0xFFEBDCBB));
  for (final (x, y) in const [(-16.0, -16.0), (-13.0, -52.0), (11.0, -28.0)]) {
    _box(c, x, y, 8, 4, const Color(0xFFDCC79C), 2);
  }
  _door(c, 0, 17, 25, const Color(0xFF9A6B4A));
  c.drawCircle(const Offset(0, -43), 6, _f(const Color(0xFF7DD3FC)));
  c.drawCircle(const Offset(0, -43), 6, _s(const Color(0xFFC59F68), 2.5));
  c.drawPath(
    Path()
      ..moveTo(-22, -70)
      ..quadraticBezierTo(-14, -98, 0, -99)
      ..quadraticBezierTo(14, -98, 22, -70)
      ..close(),
    _f(const Color(0xFFF87171)),
  );
  c.drawPath(
    Path()
      ..moveTo(5, -70)
      ..quadraticBezierTo(8, -92, 0, -99)
      ..quadraticBezierTo(14, -98, 22, -70)
      ..close(),
    _f(const Color(0xFFDC5252)),
  );
  // 날개.
  c.save();
  c.translate(0, -76);
  c.rotate(0.35);
  for (var k = 0; k < 4; k++) {
    c.rotate(pi / 2);
    _box(c, 3, -44, 13, 34, Colors.white, 3);
    for (final y in const [-36.0, -27.0, -18.0]) {
      c.drawLine(Offset(3, y), Offset(16, y), _s(const Color(0xFFD9C7A0), 1.5));
    }
    c.drawLine(
      Offset.zero,
      const Offset(0, -46),
      _s(const Color(0xFF9A6B4A), 4),
    );
  }
  c.drawCircle(Offset.zero, 6, _f(const Color(0xFF7C5236)));
  c.restore();
  // 울타리.
  final fence = _s(const Color(0xFFFFFFFF), 4);
  for (final s in const [-1.0, 1.0]) {
    c.drawLine(Offset(34 * s, -10), Offset(64 * s, -10), fence);
    for (final x in const [38.0, 49.0, 60.0]) {
      c.drawLine(Offset(x * s, -16), Offset(x * s, 0), fence);
    }
  }
}

void _treeHouse(Canvas c) {
  groundShadow(c, 112);
  // 굵은 줄기.
  c.drawPath(
    Path()
      ..moveTo(-40, 2)
      ..quadraticBezierTo(-24, -8, -24, -60)
      ..lineTo(24, -60)
      ..quadraticBezierTo(24, -8, 40, 2)
      ..quadraticBezierTo(0, 9, -40, 2),
    _f(const Color(0xFF8A6246)),
  );
  c.drawPath(
    Path()
      ..moveTo(12, 5)
      ..quadraticBezierTo(16, -20, 12, -60)
      ..lineTo(24, -60)
      ..quadraticBezierTo(24, -8, 40, 2)
      ..close(),
    _f(const Color(0xFF6F4C36)),
  );
  // 잎.
  const dark = Color(0xFF1F6F50), mid = Color(0xFF2E8B63);
  for (final (x, y, r) in const [
    (-38.0, -66.0, 25.0),
    (38.0, -64.0, 25.0),
    (0.0, -66.0, 28.0),
  ]) {
    c.drawCircle(Offset(x, y), r, _f(dark));
  }
  for (final (x, y, r) in const [
    (-32.0, -80.0, 23.0),
    (31.0, -79.0, 23.0),
    (0.0, -90.0, 29.0),
  ]) {
    c.drawCircle(Offset(x, y), r, _f(mid));
  }
  for (final (x, y, r) in const [
    (-37.0, -88.0, 8.0),
    (-7.0, -102.0, 11.0),
    (27.0, -88.0, 7.0),
  ]) {
    c.drawCircle(Offset(x, y), r, _f(const Color(0xFF55B384)));
  }
  _door(c, -3, 21, 30, const Color(0xFF4A3021));
  _door(c, -3, 15, 26, const Color(0xFFE0A458));
  c.drawCircle(const Offset(1, -11), 1.8, _f(const Color(0xFF4A3021)));
  c.drawCircle(const Offset(0, -43), 7.5, _f(const Color(0xFF4A3021)));
  c.drawCircle(const Offset(0, -43), 5.5, _f(const Color(0xFFFDE68A)));
}

void _lighthouse(Canvas c) {
  // 섬.
  c.drawOval(
    Rect.fromCenter(center: const Offset(0, 5), width: 142, height: 38),
    _f(Colors.white.withValues(alpha: 0.5)),
  );
  c.drawOval(
    Rect.fromCenter(center: const Offset(0, 2), width: 122, height: 30),
    _f(const Color(0xFFF5DFA9)),
  );
  c.drawOval(
    Rect.fromCenter(center: const Offset(-3, -3), width: 98, height: 22),
    _f(const Color(0xFF6CCB96)),
  );
  // 불빛.
  c.drawPath(
    Path()
      ..moveTo(0, -86)
      ..lineTo(-74, -106)
      ..lineTo(-74, -66)
      ..close(),
    _f(const Color(0xFFFFF3B0).withValues(alpha: 0.55)),
  );
  final body = Path()
    ..addPolygon(const [
      Offset(-18, -4),
      Offset(-11, -76),
      Offset(11, -76),
      Offset(18, -4),
    ], true);
  c.drawPath(body, _f(Colors.white));
  c.save();
  c.clipPath(body);
  _box(c, -20, -62, 40, 14, const Color(0xFFF87171));
  _box(c, -20, -34, 40, 14, const Color(0xFFF87171));
  _box(c, 5, -80, 20, 80, const Color(0xFF1E3A5F).withValues(alpha: 0.12));
  c.restore();
  c.save();
  c.translate(0, -4);
  _door(c, 0, 11, 15, const Color(0xFF7C5236));
  c.restore();
  _box(c, -15, -80, 30, 6, const Color(0xFF475A7D), 2);
  _box(c, -8, -94, 16, 14, const Color(0xFFFFE27A), 2);
  c.drawPath(
    Path()
      ..moveTo(-13, -93)
      ..quadraticBezierTo(0, -112, 13, -93)
      ..close(),
    _f(const Color(0xFFDC5252)),
  );
  // 집.
  _box(c, 24, -20, 24, 17, const Color(0xFFFFF8E7), 2);
  _poly(
      c,
      const [
        Offset(20, -18),
        Offset(36, -32),
        Offset(52, -18),
      ],
      const Color(0xFF4F8FC0));
  _box(c, 32, -14, 8, 7, const Color(0xFF7DD3FC), 1.5);
  c.drawCircle(const Offset(-36, -10), 9, _f(const Color(0xFF3FA777)));
  c.drawCircle(const Offset(-27, -7), 7, _f(const Color(0xFF4DBB8C)));
}

void _cabin(Canvas c) {
  groundShadow(c, 128);
  // 뒤의 큰 단풍나무.
  _box(c, 30, -44, 11, 44, const Color(0xFF7C5236), 4);
  for (final (x, y, r, col) in const [
    (35.0, -58.0, 27.0, Color(0xFFD9663B)),
    (22.0, -76.0, 21.0, Color(0xFFE67A42)),
    (46.0, -78.0, 20.0, Color(0xFFF0954A)),
    (30.0, -90.0, 15.0, Color(0xFFF6B25C)),
  ]) {
    c.drawCircle(Offset(x, y), r, _f(col));
  }
  // 굴뚝과 연기.
  _box(c, -38, -72, 11, 26, const Color(0xFFB0654B), 2);
  for (final (x, y, r) in const [
    (-32.0, -82.0, 5.0),
    (-27.0, -93.0, 7.0),
    (-19.0, -106.0, 9.0),
  ]) {
    c.drawCircle(Offset(x, y), r, _f(Colors.white.withValues(alpha: 0.75)));
  }
  _box(c, -48, -38, 66, 38, const Color(0xFFC58A5A), 3);
  for (final y in const [-28.0, -18.0, -8.0]) {
    c.drawLine(Offset(-47, y), Offset(17, y), _s(const Color(0xFFA8703F), 2));
  }
  _poly(
      c,
      const [
        Offset(-57, -35),
        Offset(-38, -65),
        Offset(8, -65),
        Offset(27, -35),
      ],
      const Color(0xFF8E3F35));
  _poly(
      c,
      const [
        Offset(-57, -35),
        Offset(-53, -41),
        Offset(23, -41),
        Offset(27, -35),
      ],
      const Color(0xFF73302A));
  _door(c, -30, 16, 25, const Color(0xFF5B3A1A));
  _box(c, -10, -27, 18, 14, const Color(0xFFFFE08A), 2);
  c.drawLine(
    const Offset(-1, -27),
    const Offset(-1, -13),
    _s(const Color(0xFF5B3A1A), 2),
  );
  // 호박.
  for (final (x, r) in const [(48.0, 8.0), (60.0, 5.5)]) {
    c.drawOval(
      Rect.fromCenter(center: Offset(x, -r + 2), width: r * 2.5, height: r * 2),
      _f(const Color(0xFFEE7F33)),
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(x, -r + 2), width: r, height: r * 2),
      _f(const Color(0xFFF79A4F)),
    );
    c.drawLine(
      Offset(x, -r * 2 + 2),
      Offset(x + 2, -r * 2 - 2),
      _s(const Color(0xFF3F8A5A), 3),
    );
  }
}

void _pyramids(Canvas c) {
  // 지는 해.
  c.drawCircle(const Offset(20, -58), 46, _f(const Color(0x33FFF3C4)));
  c.drawCircle(const Offset(20, -58), 34, _f(const Color(0xFFFFE3A3)));
  groundShadow(c, 134);
  void pyr(double x, double w, double h) {
    _poly(
        c,
        [
          Offset(x - w, 0),
          Offset(x, -h),
          Offset(x + w, 0),
        ],
        const Color(0xFFF3B778));
    _poly(
        c,
        [
          Offset(x + w * 0.24, 0),
          Offset(x, -h),
          Offset(x + w, 0),
        ],
        const Color(0xFFCF7F63));
    for (final k in const [0.3, 0.55, 0.78]) {
      c.drawLine(
        Offset(x - w * k * 0.9, -h * (1 - k)),
        Offset(x + w * 0.24 * k, -h * (1 - k)),
        _s(const Color(0xFFE09D62), 2),
      );
    }
  }

  pyr(28, 38, 50);
  pyr(-16, 52, 76);
  _door(c, -23, 13, 17, const Color(0xFF7A3F4E));
  // 야자수.
  c.drawPath(
    Path()
      ..moveTo(56, 2)
      ..quadraticBezierTo(52, -18, 58, -36),
    _s(const Color(0xFF8B5E3C), 5),
  );
  for (final a in const [-2.9, -2.2, -1.2, -0.4, 0.25]) {
    final e = Offset(58 + cos(a) * 19, -36 + sin(a) * 12 + 4);
    c.drawPath(
      Path()
        ..moveTo(58, -36)
        ..quadraticBezierTo((58 + e.dx) / 2, min(-36, e.dy) - 8, e.dx, e.dy),
      _s(const Color(0xFF4E9E84), 5),
    );
  }
}

void _observatory(Canvas c) {
  // 초승달.
  const m = Offset(-46, -88);
  c.drawCircle(m, 34, _f(const Color(0x1AFDE68A)));
  c.drawPath(
      Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: m, radius: 21)),
          Path()
            ..addOval(
                Rect.fromCircle(center: m + const Offset(10, -6), radius: 18))),
      _f(const Color(0xFFFDE68A)));
  // 바위산.
  _poly(
      c,
      const [
        Offset(-70, 6),
        Offset(-44, -22),
        Offset(-26, -34),
        Offset(28, -34),
        Offset(50, -14),
        Offset(70, 6),
      ],
      const Color(0xFF52659F));
  _poly(
      c,
      const [
        Offset(12, 6),
        Offset(20, -34),
        Offset(28, -34),
        Offset(50, -14),
        Offset(70, 6),
      ],
      const Color(0xFF3F5088));
  _box(c, -26, -62, 52, 30, const Color(0xFFDDE4FF), 3);
  _box(c, 10, -62, 16, 30, const Color(0xFFB0BCE8), 3);
  // 망원경.
  c.save();
  c.translate(4, -76);
  c.rotate(-0.7);
  _box(c, 0, -6, 44, 12, const Color(0xFFFDE68A), 3);
  _box(c, 38, -8, 8, 16, const Color(0xFFF59E0B), 3);
  c.restore();
  c.drawArc(
    const Rect.fromLTWH(-30, -90, 60, 58),
    pi,
    pi,
    true,
    _f(const Color(0xFF8B9BE0)),
  );
  c.drawArc(
    const Rect.fromLTWH(-30, -90, 60, 58),
    -pi / 3,
    pi / 3,
    true,
    _f(const Color(0xFF6E7FC9)),
  );
  _box(c, -32, -64, 64, 5, const Color(0xFF5C6CB4), 2);
  c.save();
  c.translate(0, -33);
  _door(c, -4, 12, 18, const Color(0xFFFFD972));
  c.restore();
  c.drawCircle(const Offset(-17, -47), 4, _f(const Color(0xFFFFD972)));
  c.drawCircle(const Offset(13, -47), 4, _f(const Color(0xFFFFD972)));
}

void _skyCastle(Canvas c) {
  // 떠 있는 섬.
  c.drawPath(
    Path()
      ..moveTo(-58, -26)
      ..quadraticBezierTo(-34, -4, -14, 12)
      ..lineTo(2, 4)
      ..lineTo(14, 16)
      ..quadraticBezierTo(38, -4, 58, -26)
      ..close(),
    _f(const Color(0xFFA58BC9)),
  );
  c.drawOval(
    const Rect.fromLTWH(-60, -38, 120, 24),
    _f(const Color(0xFF8FE0B0)),
  );
  const wall = Color(0xFFFFFFFF), shade = Color(0xFFDCE4FA);
  void tower(double x, double w, double h, Color roof) {
    _box(c, x - w / 2, -30 - h, w, h + 4, wall, 2);
    _box(c, x + w * 0.12, -30 - h, w * 0.38, h + 4, shade, 2);
    _poly(
        c,
        [
          Offset(x - w / 2 - 4, -28 - h),
          Offset(x, -30 - h - w * 1.15),
          Offset(x + w / 2 + 4, -28 - h),
        ],
        roof);
    _box(c, x - 2.5, -30 - h + 9, 5, 9, const Color(0xFF7B93D6), 2.5);
  }

  tower(-28, 17, 26, const Color(0xFFFF9FB5));
  tower(28, 17, 26, const Color(0xFFFF9FB5));
  _box(c, -24, -50, 48, 24, wall, 2);
  tower(0, 21, 38, const Color(0xFF8AA6F5));
  c.save();
  c.translate(0, -26);
  _door(c, 0, 13, 16, const Color(0xFF8A6246));
  c.restore();
  // 섬을 받치는 구름.
  for (final (x, y, r) in const [
    (-46.0, -8.0, 13.0),
    (-30.0, 0.0, 15.0),
    (36.0, -2.0, 15.0),
    (52.0, -8.0, 11.0),
  ]) {
    c.drawCircle(Offset(x, y), r, _f(Colors.white));
  }
}

void _clam(Canvas c) {
  groundShadow(c, 124);
  // 물풀.
  for (final (x, h) in const [
    (-58.0, 50.0),
    (-48.0, 34.0),
    (56.0, 56.0),
    (46.0, 32.0),
  ]) {
    c.drawPath(
      Path()
        ..moveTo(x, 2)
        ..quadraticBezierTo(x - 10, -h * 0.35, x, -h * 0.6)
        ..quadraticBezierTo(x + 7, -h * 0.8, x, -h),
      _s(const Color(0xFF2FA58A), 6),
    );
  }
  // 위 껍데기.
  final top = Path()..moveTo(-42, -20);
  for (var k = 0; k < 5; k++) {
    final a0 = pi + k * pi / 5, a1 = a0 + pi / 5, am = (a0 + a1) / 2;
    top.quadraticBezierTo(
      cos(am) * 54,
      -20 + sin(am) * 72,
      cos(a1) * 42,
      -20 + sin(a1) * 56,
    );
  }
  c.drawPath(top..close(), _f(const Color(0xFFFFA9BC)));
  for (var k = 1; k < 5; k++) {
    final a = pi + k * pi / 5;
    c.drawLine(
      const Offset(0, -18),
      Offset(cos(a) * 38, -20 + sin(a) * 51),
      _s(const Color(0xFFF27D98), 3),
    );
  }
  c.drawOval(
    const Rect.fromLTWH(-42, -32, 84, 24),
    _f(const Color(0xFF9C3F63)),
  );
  // 진주.
  c.drawCircle(const Offset(0, -27), 13, _f(const Color(0xFFFFF6E0)));
  c.drawCircle(const Offset(-4, -32), 4, _f(Colors.white));
  c.drawPath(
    Path()
      ..moveTo(-46, -21)
      ..quadraticBezierTo(0, -9, 46, -21)
      ..quadraticBezierTo(36, 5, 0, 5)
      ..quadraticBezierTo(-36, 5, -46, -21),
    _f(const Color(0xFFFF8FA3)),
  );
  for (final x in const [-22.0, 0.0, 22.0]) {
    c.drawLine(
      Offset(x, -10),
      Offset(x * 0.7, 1),
      _s(const Color(0xFFE66F89), 3),
    );
  }
}

void _igloo(Canvas c) {
  groundShadow(c, 126, alpha: 0.12);
  const ice = Color(0xFFFFFFFF), edge = Color(0xFFA9D2E8);
  final dome = Path()
    ..addArc(const Rect.fromLTWH(-58, -62, 88, 124), pi, pi)
    ..close();
  c.drawPath(dome, _f(ice));
  c.save();
  c.clipPath(dome);
  c.drawRect(const Rect.fromLTWH(6, -64, 40, 70), _f(const Color(0xFFDDF0FA)));
  for (final y in const [-16.0, -32.0, -47.0]) {
    c.drawLine(Offset(-60, y), Offset(32, y), _s(edge, 2));
  }
  for (final (x, y) in const [
    (-42.0, 0.0),
    (4.0, 0.0),
    (-28.0, -16.0),
    (-4.0, -16.0),
    (18.0, -16.0),
    (-14.0, -32.0),
    (8.0, -32.0),
  ]) {
    c.drawLine(Offset(x, y), Offset(x, y - 15), _s(edge, 2));
  }
  c.restore();
  _door(c, -26, 34, 34, const Color(0xFFC3E3F3));
  _door(c, -26, 24, 28, const Color(0xFF3E6E96));
  // 눈사람.
  c.drawCircle(const Offset(49, -12), 14, _f(ice));
  c.drawCircle(const Offset(49, -34), 10, _f(ice));
  _box(c, 40, -28, 18, 5, const Color(0xFFF87171), 2.5);
  _box(c, 53, -28, 5, 14, const Color(0xFFF87171), 2.5);
  c.drawCircle(const Offset(46, -36), 1.4, _f(const Color(0xFF1E293B)));
  c.drawCircle(const Offset(52, -36), 1.4, _f(const Color(0xFF1E293B)));
  _poly(
      c,
      const [
        Offset(49, -34),
        Offset(49, -31),
        Offset(41, -32),
      ],
      const Color(0xFFFB923C));
  _box(c, 42, -56, 14, 12, const Color(0xFF334155), 2);
  _box(c, 38, -46, 22, 4, const Color(0xFF334155), 2);
}

void _keep(Canvas c) {
  // 뒤에서 비치는 용암 빛.
  c.drawCircle(
    const Offset(0, -46),
    72,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x88FF7A3D), Color(0x00FF7A3D)],
      ).createShader(Rect.fromCircle(center: const Offset(0, -46), radius: 72)),
  );
  const wall = Color(0xFF6B4055), dark = Color(0xFF55303F);
  const glow = Color(0xFFFFB347);
  void battlement(double l, double w, double top) {
    for (var x = l; x < l + w - 2; x += 10) {
      _box(c, x, top - 7, 6, 9, wall, 1);
    }
  }

  void tower(double x, double w, double h) {
    _box(c, x - w / 2, -h, w, h, wall, 2);
    _box(c, x + w * 0.15, -h, w * 0.35, h, dark, 2);
    battlement(x - w / 2, w + 2, -h);
    _box(c, x - 3, -h + 12, 6, 11, glow, 3);
  }

  tower(-44, 24, 62);
  tower(44, 24, 62);
  _box(c, -36, -44, 72, 44, wall, 2);
  battlement(-32, 66, -44);
  tower(0, 30, 86);
  c.drawLine(const Offset(0, -92), const Offset(0, -114), _s(dark, 3));
  _poly(
      c,
      const [
        Offset(1, -114),
        Offset(22, -107),
        Offset(1, -100),
      ],
      const Color(0xFFFF7A3D));
  _door(c, 0, 24, 30, const Color(0xFF2A121B));
  _door(c, 0, 16, 24, const Color(0xFFFF7A3D));
  _door(c, 0, 8, 14, const Color(0xFFFFD972));
  // 해자.
  c.drawOval(
    const Rect.fromLTWH(-68, -4, 136, 18),
    _f(const Color(0xFFFF7A3D)),
  );
  c.drawOval(const Rect.fromLTWH(-48, -1, 88, 9), _f(const Color(0xFFFFC94D)));
  _box(c, -11, -4, 22, 19, const Color(0xFF8A6246), 1);
}

/// 지금 보고 있는 지역의 공기: 꽃잎, 반딧불, 눈, 불티 …
/// 화면에 고정된 가벼운 점들이라 지도를 다시 그리지 않는다.
class AmbientPainter extends CustomPainter {
  AmbientPainter(this.kind, this.time) : super(repaint: time);
  final ZoneKind kind;

  /// 0→1을 되풀이한다. 점마다 정수 바퀴만 돌아서 이음새가 없다.
  final Animation<double> time;

  @override
  bool shouldRepaint(AmbientPainter old) => old.kind != kind;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(kind.index * 31 + 5);
    final t = time.value;
    // 떨어지는 것(+1)과 떠오르는 것(-1), 제자리에서 깜빡이는 것(0).
    final dir = switch (kind) {
      ZoneKind.coral || ZoneKind.lava => -1.0,
      ZoneKind.forest || ZoneKind.night || ZoneKind.lake => 0.0,
      _ => 1.0,
    };
    final count = kind == ZoneKind.ice ? 26 : 14;
    for (var i = 0; i < count; i++) {
      final x0 = r.nextDouble(), y0 = r.nextDouble();
      final z = 0.6 + r.nextDouble() * 0.8;
      final turns = 1 + r.nextInt(2);
      final ph = r.nextDouble() * 2 * pi;
      final wave = sin(t * 2 * pi * (turns + 1) + ph);
      final y = dir == 0
          ? y0 * size.height + wave * 10
          : ((y0 + dir * t * turns) % 1.0) * (size.height + 40) - 20;
      final x = x0 * size.width +
          (dir == 0 ? cos(t * 2 * pi * turns + ph) * 16 : wave * 14);
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(z);
      _bit(canvas, i, wave);
      canvas.restore();
    }
  }

  void _bit(Canvas c, int i, double wave) {
    final blink = 0.5 + 0.5 * wave;
    void petal(Color col) {
      c.rotate(wave + i);
      c.drawOval(const Rect.fromLTWH(-5, -2.8, 10, 5.6), _f(col));
    }

    void glow(Color col) {
      c.drawCircle(Offset.zero, 7, _f(col.withValues(alpha: 0.22 * blink)));
      c.drawCircle(
        Offset.zero,
        2.4,
        _f(col.withValues(alpha: 0.25 + 0.7 * blink)),
      );
    }

    switch (kind) {
      case ZoneKind.meadow:
        petal(i.isEven ? const Color(0xE6FFFFFF) : const Color(0xE6FBCFE8));
      case ZoneKind.forest:
        glow(const Color(0xFFFFF59D));
      case ZoneKind.lake:
        c.drawOval(
          const Rect.fromLTWH(-13, -1.5, 26, 3),
          _f(Colors.white.withValues(alpha: 0.5 * blink)),
        );
      case ZoneKind.autumn:
        petal(i.isEven ? const Color(0xE6E67A42) : const Color(0xE6D9663B));
      case ZoneKind.sunset:
        c.drawCircle(Offset.zero, 2.2, _f(const Color(0x99FFF3C4)));
      case ZoneKind.night:
        glow(const Color(0xFFFDE68A));
      case ZoneKind.cloud:
        c.drawCircle(Offset.zero, 2.6, _f(const Color(0xD9FFFFFF)));
      case ZoneKind.coral:
        c.drawCircle(Offset.zero, 5, _s(const Color(0x99FFFFFF), 1.6));
        c.drawCircle(const Offset(-1.6, -1.6), 1.3, _f(Colors.white));
      case ZoneKind.ice:
        c.drawCircle(Offset.zero, 3, _f(const Color(0xF2FFFFFF)));
      case ZoneKind.lava:
        glow(i.isEven ? const Color(0xFFFF9A4D) : const Color(0xFFFFC94D));
    }
  }
}
