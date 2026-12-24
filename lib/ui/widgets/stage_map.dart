import '../../core/lang.dart';
import 'dart:math';

import 'package:flutter/material.dart';

/// 스테이지 지도의 지역 (5스테이지씩, 마지막이 보스). 아래에서 위로 올라간다.
enum ZoneKind {
  meadow,
  forest,
  lake,
  autumn,
  sunset,
  night,
  cloud,
  coral,
  ice,
  lava
}

class ZoneStyle {
  const ZoneStyle(this.kind, this.name, this.ground, this.hill, this.a, this.b);
  final ZoneKind kind;
  final String name;

  /// 바닥색, 언덕(조금 진한 바닥)색, 장식 색 2개.
  final Color ground;
  final Color hill;
  final Color a;
  final Color b;
}

final zoneStyles = [
  ZoneStyle(ZoneKind.meadow, L('새싹 들판', 'Sprout Field'), Color(0xFFC4F1CF),
      Color(0xFFAEE7BD), Color(0xFF4CC38A), Color(0xFF2F9E6E)),
  ZoneStyle(ZoneKind.forest, L('이끼 숲', 'Mossy Woods'), Color(0xFF86D3A4),
      Color(0xFF72C492), Color(0xFF2E8B63), Color(0xFF1F6F50)),
  ZoneStyle(ZoneKind.lake, L('안개 호수', 'Misty Lake'), Color(0xFFA5E0F2),
      Color(0xFF8BD2EA), Color(0xFF4DBB8C), Color(0xFFF9A8D4)),
  ZoneStyle(ZoneKind.autumn, L('단풍 골짜기', 'Maple Valley'), Color(0xFFFDE3AE),
      Color(0xFFF9D48C), Color(0xFFF0954A), Color(0xFFD9663B)),
  ZoneStyle(ZoneKind.sunset, L('노을 사막', 'Sunset Desert'), Color(0xFFFBC3AB),
      Color(0xFFF6A897), Color(0xFF4E9E84), Color(0xFFC9667A)),
  ZoneStyle(ZoneKind.night, L('별밤 봉우리', 'Starry Peak'), Color(0xFF2A3B70),
      Color(0xFF223160), Color(0xFF8B9BE0), Color(0xFFFDE68A)),
  ZoneStyle(ZoneKind.cloud, L('구름 섬', 'Cloud Isle'), Color(0xFFD6E4FF),
      Color(0xFFC2D5FB), Color(0xFFFFFFFF), Color(0xFFFFC94D)),
  ZoneStyle(ZoneKind.coral, L('산호 바다', 'Coral Sea'), Color(0xFF7FD6E0),
      Color(0xFF69C8D5), Color(0xFFFF8FA3), Color(0xFFFFB86B)),
  ZoneStyle(ZoneKind.ice, L('얼음 동굴', 'Ice Cave'), Color(0xFFCFEAF7),
      Color(0xFFB7DDF1), Color(0xFF7CC4E8), Color(0xFFFFFFFF)),
  ZoneStyle(ZoneKind.lava, L('용암 성', 'Lava Keep'), Color(0xFF4B2433),
      Color(0xFF3C1B29), Color(0xFFFF7A3D), Color(0xFFFFC94D)),
];

/// 지도 위 좌표 (폭에 따라 정해짐). y는 위가 0.
class MapLayout {
  MapLayout(this.width, this.count, {required this.top, required this.bottom});
  final double width;
  final int count;

  /// 맨 위·맨 아래 여백 (떠 있는 UI가 가리지 않게).
  final double top;
  final double bottom;

  static const gap = 116.0;
  static const gate = 84.0;
  static const perZone = 5;

  int get zones => (count / perZone).ceil();
  double get height => top + bottom + (count - 1) * gap + (zones - 1) * gate;

  Offset node(int i) {
    final amp = min(width * 0.27, 112.0);
    return Offset(
      width / 2 + amp * sin(i * 1.12 + 0.35),
      height - bottom - i * gap - (i ~/ perZone) * gate,
    );
  }

  /// 지역 z와 z-1 사이 경계 (표지판 자리).
  double gateY(int z) =>
      (node(z * perZone).dy + node(z * perZone - 1).dy) / 2 - 4;

  double zoneTop(int z) => z >= zones - 1 ? 0 : gateY(z + 1);
  double zoneBottom(int z) => z == 0 ? height : gateY(z);

  /// 길 위의 위치. t = 스테이지 순번 (2.5면 3번째와 4번째 사이 한가운데).
  Offset along(double t) {
    final i = t.floor().clamp(0, count - 1);
    if (i >= count - 1) return node(count - 1);
    final k = t - i;
    final p = node(i), q = node(i + 1);
    return Offset(
        p.dx + (q.dx - p.dx) * k * k * (3 - 2 * k), p.dy + (q.dy - p.dy) * k);
  }

  /// 높이 y에서 길의 x (장식이 길을 덮지 않게).
  double roadX(double y) {
    if (y >= node(0).dy) return node(0).dx;
    for (var i = 0; i < count - 1; i++) {
      final p = node(i).dy, q = node(i + 1).dy;
      if (y <= p && y >= q) return along(i + (p - y) / (p - q)).dx;
    }
    return node(count - 1).dx;
  }

  Path road(double from, double to) {
    final path = Path();
    // 빈 길이면 (0,0)에서 선이 시작되지 않게 빈 채로 돌려준다.
    if (to <= from) return path;
    for (var t = from; t < to; t += 0.04) {
      final p = along(t);
      t == from ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final e = along(to);
    path.lineTo(e.dx, e.dy);
    return path;
  }
}

/// 지역 하나의 바닥과 장식.
class ZonePainter extends CustomPainter {
  ZonePainter(this.map, this.zone);
  final MapLayout map;
  final int zone;

  /// 위 지역을 덮는 언덕 물결의 높이.
  static const lip = 34.0;

  @override
  bool shouldRepaint(ZonePainter old) =>
      old.map.width != map.width || old.map.height != map.height;

  @override
  void paint(Canvas canvas, Size size) {
    final s = zoneStyles[zone % zoneStyles.length];
    final w = size.width, h = size.height;
    final rnd = Random(zone * 97 + 11);
    final summit = zone == map.zones - 1;

    Path wave(double y, double phase, double amp) {
      final p = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w + 6; x += 6) {
        p.lineTo(x, y + amp * sin(x / w * pi * 2 + phase));
      }
      return p
        ..lineTo(w + 6, h)
        ..close();
    }

    if (summit) {
      canvas.drawRect(Offset.zero & size, Paint()..color = s.ground);
    } else {
      canvas.drawPath(wave(lip * 0.4, zone * 1.7, 10), Paint()..color = s.hill);
      canvas.drawPath(
          wave(lip * 0.9, zone * 1.7 + 0.8, 10), Paint()..color = s.ground);
    }

    // 완만한 언덕 무늬.
    for (var y = lip + 130; y < h - 60; y += 230) {
      final left = rnd.nextBool();
      final r = Rect.fromCenter(
          center: Offset(left ? w * 0.08 : w * 0.92, y + rnd.nextInt(60)),
          width: w * (0.8 + rnd.nextDouble() * 0.3),
          height: 110 + rnd.nextDouble() * 50);
      canvas.drawOval(r, Paint()..color = s.hill);
    }

    if (s.kind == ZoneKind.night) _sky(canvas, size, rnd);

    // 장식: 길에서 떨어진 곳에만.
    final top = summit ? 150.0 : lip + 34;
    for (var y = top; y < h - 26; y += 54) {
      for (final left in [true, false]) {
        if (rnd.nextDouble() < 0.28) continue;
        final yy = y + rnd.nextInt(14);
        final roadX = map.roadX(map.zoneTop(zone) - (summit ? 0 : lip) + yy);
        final lo = left ? 20.0 : roadX + 74;
        final hi = left ? roadX - 74 : w - 20;
        if (hi <= lo) continue;
        final x = lo + (hi - lo) * rnd.nextDouble();
        _decor(canvas, Offset(x, yy), s, rnd);
      }
    }
  }

  void _sky(Canvas c, Size size, Random rnd) {
    for (var k = 0; k < 70; k++) {
      c.drawCircle(
          Offset(rnd.nextDouble() * size.width,
              rnd.nextDouble() * size.height * 0.92),
          rnd.nextDouble() * 1.5 + 0.7,
          Paint()
            ..color =
                Colors.white.withValues(alpha: 0.35 + rnd.nextDouble() * 0.5));
    }
    final m = Offset(size.width * 0.24, 172);
    c.drawPath(
        Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromCircle(center: m, radius: 30)),
            Path()
              ..addOval(Rect.fromCircle(
                  center: m + const Offset(13, -8), radius: 25))),
        Paint()..color = const Color(0xFFFDE68A));
  }

  void _decor(Canvas c, Offset o, ZoneStyle s, Random r) {
    final k = r.nextInt(10);
    final z = 0.85 + r.nextDouble() * 0.4;
    c.save();
    c.translate(o.dx, o.dy);
    c.scale(z);
    switch (s.kind) {
      case ZoneKind.meadow:
        k < 4
            ? _flower(c, r)
            : k < 8
                ? _bush(c, s.a, s.b)
                : _tuft(c, s.b);
      case ZoneKind.forest:
        k < 6
            ? _pine(c, s.a, s.b)
            : k < 8
                ? _mushroom(c)
                : _rock(c, const Color(0xFF9CB8A6), s.a);
      case ZoneKind.lake:
        k < 4
            ? _lily(c, s.a, k.isEven ? s.b : null)
            : k < 7
                ? _ripple(c)
                : _reed(c, s.a);
      case ZoneKind.autumn:
        k < 6
            ? _tree(c, k.isEven ? s.a : s.b)
            : k < 8
                ? _rock(c, const Color(0xFFD9C39A), const Color(0xFFC2A873))
                : _tuft(c, s.b);
      case ZoneKind.sunset:
        k < 4
            ? _cactus(c, s.a)
            : k < 7
                ? _rock(c, const Color(0xFFE08E86), s.b)
                : _dune(c, s.hill, s.b);
      case ZoneKind.night:
        k < 3
            ? _crystal(c, s.a)
            : k < 5
                ? _star(c, s.b)
                : k < 8
                    ? _pine(c, const Color(0xFF3F5596), const Color(0xFF354884))
                    : _rock(
                        c, const Color(0xFF4A5C9C), const Color(0xFF3B4C88));
      case ZoneKind.cloud:
        k < 6
            ? _puff(c, s.a)
            : k < 8
                ? _star(c, s.b)
                : _rainbow(c);
      case ZoneKind.coral:
        k < 5
            ? _coral(c, k.isEven ? s.a : s.b)
            : k < 8
                ? _bubbles(c)
                : _ripple(c);
      case ZoneKind.ice:
        k < 4
            ? _crystal(c, s.a)
            : k < 7
                ? _pine(c, const Color(0xFFF1FAFF), const Color(0xFFB5D9EC))
                : _rock(c, Colors.white, const Color(0xFFA9D2E8));
      case ZoneKind.lava:
        k < 4
            ? _volcano(c, s.a, s.b)
            : k < 7
                ? _pool(c, s.a, s.b)
                : _rock(c, const Color(0xFF7A3F4E), const Color(0xFF5E2E3D));
    }
    c.restore();
  }

  static Paint _f(Color c) => Paint()..color = c;

  void _flower(Canvas c, Random r) {
    const colors = [Color(0xFFFFFFFF), Color(0xFFFDE68A), Color(0xFFFBCFE8)];
    for (final o in const [Offset(-9, 2), Offset(5, -5), Offset(10, 7)]) {
      final col = colors[r.nextInt(3)];
      for (var a = 0; a < 5; a++) {
        c.drawCircle(
            o + Offset(cos(a * 1.257), sin(a * 1.257)) * 3.4, 2.6, _f(col));
      }
      c.drawCircle(o, 2, _f(const Color(0xFFF59E0B)));
    }
  }

  void _bush(Canvas c, Color a, Color b) {
    c.drawOval(const Rect.fromLTWH(-22, 2, 44, 14), _f(b));
    c.drawCircle(const Offset(-11, 2), 11, _f(a));
    c.drawCircle(const Offset(10, 3), 10, _f(a));
    c.drawCircle(const Offset(0, -6), 13, _f(a));
    c.drawCircle(
        const Offset(-4, -9), 3.5, _f(Colors.white.withValues(alpha: 0.35)));
  }

  void _tuft(Canvas c, Color col) {
    final p = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(0, 6), const Offset(0, -6), p);
    c.drawLine(const Offset(-4, 6), const Offset(-9, -2), p);
    c.drawLine(const Offset(4, 6), const Offset(9, -2), p);
  }

  void _pine(Canvas c, Color a, Color b) {
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, 14, 8, 12), const Radius.circular(3)),
        _f(const Color(0xFF7C5A43)));
    for (final (y, w, col) in [
      (18.0, 19.0, b),
      (4.0, 16.0, a),
      (-10.0, 12.0, a)
    ]) {
      c.drawPath(
          Path()
            ..moveTo(0, y - 24)
            ..lineTo(w, y)
            ..quadraticBezierTo(0, y + 5, -w, y)
            ..close(),
          _f(col));
    }
  }

  void _tree(Canvas c, Color a) {
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, 4, 8, 22), const Radius.circular(3)),
        _f(const Color(0xFF8B5E3C)));
    c.drawCircle(const Offset(0, -6), 18, _f(a));
    c.drawCircle(
        const Offset(-5, -12), 5, _f(Colors.white.withValues(alpha: 0.28)));
  }

  void _mushroom(Canvas c) {
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-5, -1, 10, 13), const Radius.circular(4)),
        _f(const Color(0xFFFFF7ED)));
    c.drawArc(const Rect.fromLTWH(-13, -13, 26, 26), pi, pi, true,
        _f(const Color(0xFFF87171)));
    for (final o in const [Offset(-5, -5), Offset(3, -8), Offset(7, -3)]) {
      c.drawCircle(o, 2, _f(Colors.white));
    }
  }

  void _rock(Canvas c, Color a, Color b) {
    c.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-17, -8, 34, 20),
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(18),
            bottomLeft: const Radius.circular(6),
            bottomRight: const Radius.circular(6)),
        _f(b));
    c.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-17, -10, 28, 17),
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomRight: const Radius.circular(12)),
        _f(a));
  }

  void _lily(Canvas c, Color a, Color? flower) {
    c.drawArc(
        const Rect.fromLTWH(-19, -9, 38, 22), 0.5, pi * 2 - 0.7, true, _f(a));
    if (flower != null) {
      for (var k = 0; k < 5; k++) {
        c.drawCircle(Offset(-3 + cos(k * 1.257) * 5, -3 + sin(k * 1.257) * 4),
            4, _f(flower));
      }
      c.drawCircle(const Offset(-3, -3), 2.6, _f(const Color(0xFFFDE68A)));
    }
  }

  void _ripple(Canvas c) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c.drawPath(
        Path()
          ..moveTo(-18, 0)
          ..quadraticBezierTo(-9, -7, 0, 0)
          ..quadraticBezierTo(9, 7, 18, 0),
        p);
    c.drawLine(const Offset(-6, 10), const Offset(8, 10), p);
  }

  void _reed(Canvas c, Color a) {
    final p = Paint()
      ..color = a
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final x in const [-7.0, 0.0, 7.0]) {
      c.drawLine(Offset(x * 0.5, 14), Offset(x, -10 - (x == 0 ? 6 : 0)), p);
      c.drawOval(
          Rect.fromCenter(
              center: Offset(x, -12 - (x == 0 ? 6 : 0)), width: 6, height: 13),
          _f(const Color(0xFF9A6B4A)));
    }
  }

  void _cactus(Canvas c, Color a) {
    final p = Paint()
      ..color = a
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(0, 16), const Offset(0, -18), p);
    p.strokeWidth = 7;
    for (final (x, y) in const [(-13.0, 2.0), (13.0, -4.0)]) {
      c.drawLine(Offset(0, y + 4), Offset(x, y + 4), p);
      c.drawLine(Offset(x, y + 4), Offset(x, y - 7), p);
    }
    c.drawCircle(const Offset(0, -23), 4, _f(const Color(0xFFFDA4AF)));
  }

  void _dune(Canvas c, Color a, Color b) {
    c.drawArc(const Rect.fromLTWH(-28, -10, 56, 30), pi, pi, true,
        _f(b.withValues(alpha: 0.35)));
    c.drawArc(const Rect.fromLTWH(-16, -4, 44, 18), pi, pi, true, _f(a));
  }

  void _crystal(Canvas c, Color a) {
    for (final (x, h, w) in const [
      (-9.0, 18.0, 7.0),
      (8.0, 15.0, 6.0),
      (0.0, 30.0, 9.0)
    ]) {
      final p = Path()
        ..moveTo(x, 12 - h - 8)
        ..lineTo(x + w, 12 - h + 4)
        ..lineTo(x + w * 0.8, 12)
        ..lineTo(x - w * 0.8, 12)
        ..lineTo(x - w, 12 - h + 4)
        ..close();
      c.drawPath(p, _f(a));
      c.drawPath(
          Path()
            ..moveTo(x, 12 - h - 8)
            ..lineTo(x, 12)
            ..lineTo(x - w * 0.8, 12)
            ..lineTo(x - w, 12 - h + 4)
            ..close(),
          _f(Colors.white.withValues(alpha: 0.28)));
    }
  }

  void _puff(Canvas c, Color a) {
    c.drawOval(
        const Rect.fromLTWH(-24, 4, 48, 14), _f(const Color(0xFFB3C8F2)));
    c.drawCircle(const Offset(-11, 2), 11, _f(a));
    c.drawCircle(const Offset(11, 3), 10, _f(a));
    c.drawCircle(const Offset(0, -5), 14, _f(a));
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-22, 1, 44, 13), const Radius.circular(7)),
        _f(a));
  }

  void _rainbow(Canvas c) {
    const colors = [Color(0xFFFF9AA2), Color(0xFFFFD97D), Color(0xFF8FD3F4)];
    for (var k = 0; k < 3; k++) {
      c.drawArc(
          Rect.fromCircle(center: const Offset(0, 10), radius: 22 - k * 6.0),
          pi,
          pi,
          false,
          Paint()
            ..color = colors[k]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6);
    }
  }

  void _coral(Canvas c, Color a) {
    final p = Paint()
      ..color = a
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(0, 14), const Offset(0, -14), p);
    for (final (x, y) in const [(-11.0, 2.0), (11.0, -3.0), (-8.0, -9.0)]) {
      c.drawLine(Offset(0, y + 7), Offset(x, y), p);
      c.drawLine(Offset(x, y), Offset(x, y - 7), p);
    }
  }

  void _bubbles(Canvas c) {
    for (final (o, r) in const [
      (Offset(-7, 6), 7.0),
      (Offset(6, -2), 5.0),
      (Offset(-2, -13), 3.5)
    ]) {
      c.drawCircle(o, r, _f(Colors.white.withValues(alpha: 0.45)));
      c.drawCircle(o - Offset(r * 0.3, r * 0.3), r * 0.28, _f(Colors.white));
    }
  }

  void _volcano(Canvas c, Color a, Color b) {
    c.drawPath(
        Path()
          ..moveTo(-26, 16)
          ..lineTo(-9, -14)
          ..lineTo(9, -14)
          ..lineTo(26, 16)
          ..close(),
        _f(const Color(0xFF7A3F4E)));
    c.drawPath(
        Path()
          ..moveTo(-9, -14)
          ..lineTo(9, -14)
          ..lineTo(12, -8)
          ..lineTo(6, -2)
          ..lineTo(1, -8)
          ..lineTo(-5, 2)
          ..lineTo(-12, -8)
          ..close(),
        _f(a));
    c.drawCircle(const Offset(-3, -21), 3, _f(b));
    c.drawCircle(const Offset(5, -26), 2.2, _f(a));
  }

  void _pool(Canvas c, Color a, Color b) {
    c.drawOval(const Rect.fromLTWH(-24, -8, 48, 20), _f(a));
    c.drawOval(const Rect.fromLTWH(-15, -5, 28, 11), _f(b));
  }

  void _star(Canvas c, Color a) {
    final p = Path()..moveTo(0, -10);
    for (var k = 1; k < 8; k++) {
      final rr = k.isOdd ? 3.0 : 10.0;
      p.lineTo(sin(k * pi / 4) * rr, -cos(k * pi / 4) * rr);
    }
    c.drawPath(p..close(), _f(a));
  }
}

/// 스테이지를 잇는 길. 지나온 곳은 밝고, 남은 곳은 흐리다.
class RoadPainter extends CustomPainter {
  RoadPainter(this.map, this.reached);
  final MapLayout map;

  /// 여기까지 왔다 (스테이지 순번).
  final double reached;

  @override
  bool shouldRepaint(RoadPainter old) =>
      old.reached != reached ||
      old.map.width != map.width ||
      old.map.height != map.height;

  @override
  void paint(Canvas canvas, Size size) {
    Paint pen(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 맨 아래에서 첫 스테이지로 들어오는 길.
    final first = map.node(0);
    final start = Path()
      ..moveTo(size.width / 2, size.height + 40)
      ..cubicTo(size.width / 2, first.dy + 90, first.dx, first.dy + 90,
          first.dx, first.dy);
    final rest = map.road(reached, map.count - 1.0);
    canvas.drawPath(rest, pen(Colors.white.withValues(alpha: 0.38), 34));
    // 남은 길의 점선.
    for (var t = reached + 0.3; t < map.count - 1; t += 0.2) {
      if ((t - t.round()).abs() < 0.28) continue;
      canvas.drawCircle(map.along(t), 4,
          Paint()..color = Colors.white.withValues(alpha: 0.75));
    }
    final done = map.road(0, reached)..addPath(start, Offset.zero);
    canvas.drawPath(
        done.shift(const Offset(0, 6)), pen(const Color(0xFFD9B678), 42));
    canvas.drawPath(done, pen(const Color(0xFFFFF1CF), 42));
    final pebble = Paint()..color = const Color(0xFFF0D9A8);
    for (var t = 0.25; t < reached; t += 0.125) {
      if ((t - t.round()).abs() < 0.2) continue;
      final side = (t * 8).round().isEven ? 9.0 : -9.0;
      canvas.drawOval(
          Rect.fromCenter(
              center: map.along(t) + Offset(side, 0), width: 9, height: 6),
          pebble);
    }
  }
}

/// 뭉게구름 (모쿠모쿠).
class CloudPainter extends CustomPainter {
  const CloudPainter({this.color = Colors.white});
  final Color color;

  @override
  bool shouldRepaint(CloudPainter old) => old.color != color;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(0, h * 0.5, w, h * 0.5), Radius.circular(h * 0.25)))
      ..addOval(
          Rect.fromCircle(center: Offset(w * 0.33, h * 0.5), radius: h * 0.36))
      ..addOval(
          Rect.fromCircle(center: Offset(w * 0.6, h * 0.44), radius: h * 0.44));
    canvas.drawPath(path, Paint()..color = color);
  }
}
