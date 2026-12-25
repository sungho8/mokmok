import '../../core/lang.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import 'map_scenery.dart';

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
  lava,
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
  ZoneStyle(
    ZoneKind.meadow,
    L('새싹 들판', 'Sprout Field'),
    Color(0xFFC4F1CF),
    Color(0xFFAEE7BD),
    Color(0xFF4CC38A),
    Color(0xFF2F9E6E),
  ),
  ZoneStyle(
    ZoneKind.forest,
    L('이끼 숲', 'Mossy Woods'),
    Color(0xFF86D3A4),
    Color(0xFF72C492),
    Color(0xFF2E8B63),
    Color(0xFF1F6F50),
  ),
  ZoneStyle(
    ZoneKind.lake,
    L('안개 호수', 'Misty Lake'),
    Color(0xFFA5E0F2),
    Color(0xFF8BD2EA),
    Color(0xFF4DBB8C),
    Color(0xFFF9A8D4),
  ),
  ZoneStyle(
    ZoneKind.autumn,
    L('단풍 골짜기', 'Maple Valley'),
    Color(0xFFFDE3AE),
    Color(0xFFF9D48C),
    Color(0xFFF0954A),
    Color(0xFFD9663B),
  ),
  ZoneStyle(
    ZoneKind.sunset,
    L('노을 사막', 'Sunset Desert'),
    Color(0xFFFBC3AB),
    Color(0xFFF6A897),
    Color(0xFF4E9E84),
    Color(0xFFC9667A),
  ),
  ZoneStyle(
    ZoneKind.night,
    L('별밤 봉우리', 'Starry Peak'),
    Color(0xFF2A3B70),
    Color(0xFF223160),
    Color(0xFF8B9BE0),
    Color(0xFFFDE68A),
  ),
  ZoneStyle(
    ZoneKind.cloud,
    L('구름 섬', 'Cloud Isle'),
    Color(0xFFD6E4FF),
    Color(0xFFC2D5FB),
    Color(0xFFFFFFFF),
    Color(0xFFFFC94D),
  ),
  ZoneStyle(
    ZoneKind.coral,
    L('산호 바다', 'Coral Sea'),
    Color(0xFF7FD6E0),
    Color(0xFF69C8D5),
    Color(0xFFFF8FA3),
    Color(0xFFFFB86B),
  ),
  ZoneStyle(
    ZoneKind.ice,
    L('얼음 동굴', 'Ice Cave'),
    Color(0xFFCFEAF7),
    Color(0xFFB7DDF1),
    Color(0xFF7CC4E8),
    Color(0xFFFFFFFF),
  ),
  ZoneStyle(
    ZoneKind.lava,
    L('용암 성', 'Lava Keep'),
    Color(0xFF4B2433),
    Color(0xFF3C1B29),
    Color(0xFFFF7A3D),
    Color(0xFFFFC94D),
  ),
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
  static const gate = 104.0;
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
      (node(z * perZone).dy + node(z * perZone - 1).dy) / 2 - 14;

  double zoneTop(int z) => z >= zones - 1 ? 0 : gateY(z + 1);
  double zoneBottom(int z) => z == 0 ? height : gateY(z);

  /// 길 위의 위치. t = 스테이지 순번 (2.5면 3번째와 4번째 사이 한가운데).
  Offset along(double t) {
    final i = t.floor().clamp(0, count - 1);
    if (i >= count - 1) return node(count - 1);
    final k = t - i;
    final p = node(i), q = node(i + 1);
    return Offset(
      p.dx + (q.dx - p.dx) * k * k * (3 - 2 * k),
      p.dy + (q.dy - p.dy) * k,
    );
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

  /// 지역 z에서 길 옆이 가장 넓은 자리 두 곳 (첫 번째는 큰 그림, 두 번째는 숲).
  /// 돌려주는 at은 바닥 가운데, scale은 자리에 맞춘 크기.
  List<({Offset at, double scale})> spots(int z) {
    final out = <({Offset at, double scale})>[];
    // 맨 위 지역은 떠 있는 UI를, 맨 아래 지역은 게임 제목을 피한다.
    final from = z == zones - 1 ? node(count - 1).dy : zoneTop(z) + 130;
    final to = z == 0 ? node(0).dy : zoneBottom(z) - 74;
    for (var n = 0; n < 2; n++) {
      ({Offset at, double scale})? best;
      for (var y = from; y <= to; y += 8) {
        if (out.any((o) => (o.at.dy - y).abs() < 190)) continue;
        var lo = width, hi = 0.0;
        for (var d = -110.0; d <= 20; d += 10) {
          final x = roadX(y + d);
          lo = min(lo, x);
          hi = max(hi, x);
        }
        final left = lo > width - hi;
        final room = (left ? lo : width - hi) - 50;
        final scale = min(room / 146, 1.12);
        if (best != null && scale <= best.scale) continue;
        best = (
          at: Offset(left ? room / 2 : width - room / 2, y),
          scale: scale,
        );
      }
      if (best != null && best.scale > 0.5) out.add(best);
    }
    return out;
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

    final light = Color.lerp(s.ground, Colors.white, 0.22)!;
    final ground = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [light, s.ground, Color.lerp(s.ground, s.hill, 0.75)!],
        stops: const [0, 0.45, 1],
      ).createShader(Offset.zero & size);
    if (summit) {
      canvas.drawRect(Offset.zero & size, ground);
    } else {
      // 위 지역에 드리운 그림자 → 뒤 언덕 → 밝은 테두리 → 바닥.
      canvas.drawPath(
        wave(lip * 0.15, zone * 1.7, 10),
        Paint()..color = const Color(0x140B2B3A),
      );
      canvas.drawPath(wave(lip * 0.4, zone * 1.7, 10), Paint()..color = s.hill);
      canvas.drawPath(
        wave(lip * 0.9, zone * 1.7 + 0.8, 10),
        Paint()..color = Color.lerp(light, Colors.white, 0.45)!,
      );
      canvas.drawPath(wave(lip * 0.9 + 4, zone * 1.7 + 0.8, 10), ground);
    }

    // 겹겹의 완만한 언덕: 위쪽 가장자리만 밝다.
    var left = rnd.nextBool();
    for (var y = lip + 110; y < h - 60; y += 150) {
      left = !left;
      final r = Rect.fromCenter(
        center: Offset(left ? w * 0.06 : w * 0.94, y + rnd.nextInt(50)),
        width: w * (0.85 + rnd.nextDouble() * 0.35),
        height: 120 + rnd.nextDouble() * 60,
      );
      canvas.drawOval(
        r.shift(const Offset(0, -3)),
        Paint()..color = light.withValues(alpha: 0.55),
      );
      canvas.drawOval(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [s.hill, s.hill.withValues(alpha: 0)],
          ).createShader(r),
      );
    }

    if (s.kind == ZoneKind.night) _sky(canvas, size, rnd);
    _texture(canvas, size, s, rnd);

    // 지도 좌표 → 이 그림의 좌표.
    final origin = map.zoneTop(zone) - (summit ? 0 : lip);
    final spots = map.spots(zone);
    final taken = <Rect>[
      // 첫 지역 아래쪽의 게임 제목 자리.
      if (zone == 0)
        Rect.fromLTRB(w / 2 - 105, map.node(0).dy + 60 - origin, w / 2 + 105,
            map.node(0).dy + 185 - origin),
    ];
    for (final (k, spot) in spots.indexed) {
      final at = spot.at - Offset(0, origin);
      final z = spot.scale;
      taken.add(
        Rect.fromLTRB(
          at.dx - 84 * z,
          at.dy - 128 * z,
          at.dx + 84 * z,
          at.dy + 34 * z,
        ),
      );
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(z);
      if (k == 0) {
        paintLandmark(canvas, s.kind);
      } else {
        _grove(canvas, s, rnd);
      }
      canvas.restore();
    }

    // 작은 장식: 길과 큰 그림에서 떨어진 곳에만. 아래 지역의 언덕에 잘리지 않게 끝을 비운다.
    final top = summit ? 150.0 : lip + 44;
    final bottom = h - (zone == 0 ? 26 : lip + 34);
    for (var y = top; y < bottom; y += 46) {
      for (final left in [true, false]) {
        if (rnd.nextDouble() < 0.2) continue;
        final yy = min(bottom, y + rnd.nextInt(14));
        final roadX = map.roadX(origin + yy);
        final lo = left ? 20.0 : roadX + 70;
        final hi = left ? roadX - 70 : w - 20;
        if (hi <= lo) continue;
        final o = Offset(lo + (hi - lo) * rnd.nextDouble(), yy);
        if (taken.any((r) => r.contains(o))) continue;
        _decor(canvas, o, s, rnd);
      }
    }
  }

  /// 바닥 결: 작은 풀잎·물결·모래알.
  void _texture(Canvas c, Size size, ZoneStyle s, Random r) {
    final dark = s.kind == ZoneKind.lava;
    final col = dark
        ? s.a.withValues(alpha: 0.28)
        : s.kind == ZoneKind.night
            ? Colors.white.withValues(alpha: 0.05)
            : Color.lerp(
                s.hill,
                s.b,
                s.kind == ZoneKind.ice ? 0.6 : 0.16,
              )!
                .withValues(alpha: 0.6);
    final p = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final n = size.width * size.height ~/ 5200;
    for (var i = 0; i < n; i++) {
      final o = Offset(
        r.nextDouble() * size.width,
        lip * 2 + r.nextDouble() * (size.height - lip * 2),
      );
      switch (s.kind) {
        case ZoneKind.meadow || ZoneKind.forest:
          c.drawLine(o, o + const Offset(-3, -5), p);
          c.drawLine(o + const Offset(3, 0), o + const Offset(5, -6), p);
        case ZoneKind.lake || ZoneKind.coral || ZoneKind.sunset:
          c.drawPath(
            Path()
              ..moveTo(o.dx - 9, o.dy)
              ..quadraticBezierTo(o.dx - 4, o.dy - 4, o.dx, o.dy)
              ..quadraticBezierTo(o.dx + 4, o.dy + 4, o.dx + 9, o.dy),
            p,
          );
        case ZoneKind.lava:
          c.drawPath(
            Path()
              ..moveTo(o.dx - 9, o.dy - 3)
              ..lineTo(o.dx - 2, o.dy + 2)
              ..lineTo(o.dx + 3, o.dy - 2)
              ..lineTo(o.dx + 10, o.dy + 4),
            p,
          );
        default:
          c.drawLine(o, o + const Offset(7, 0), p);
      }
    }
  }

  /// 그 지역 장식을 크게 몇 개 모은 덤불숲. 뒤에서 앞 순서로 그린다.
  void _grove(Canvas c, ZoneStyle s, Random r) {
    for (final (x, y, z) in const [
      (-34.0, -44.0, 1.25),
      (22.0, -50.0, 1.35),
      (-8.0, -22.0, 1.55),
      (44.0, -14.0, 1.2),
      (-46.0, -6.0, 1.15),
    ]) {
      c.save();
      c.translate(x, y);
      c.scale(z);
      _item(c, s, r, r.nextInt(z > 1.2 ? 4 : 10));
      c.restore();
    }
  }

  void _sky(Canvas c, Size size, Random rnd) {
    for (var k = 0; k < 70; k++) {
      c.drawCircle(
        Offset(
          rnd.nextDouble() * size.width,
          rnd.nextDouble() * size.height * 0.92,
        ),
        rnd.nextDouble() * 1.5 + 0.7,
        Paint()
          ..color = Colors.white.withValues(
            alpha: 0.35 + rnd.nextDouble() * 0.5,
          ),
      );
    }
    // 오로라.
    for (final (y, col) in const [
      (120.0, Color(0xFF5EEAD4)),
      (158.0, Color(0xFFA78BFA)),
    ]) {
      final path = Path()..moveTo(-20, y);
      path.cubicTo(
        size.width * 0.3,
        y - 70,
        size.width * 0.6,
        y + 60,
        size.width + 20,
        y - 40,
      );
      c.drawPath(
        path,
        Paint()
          ..color = col.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 34,
      );
    }
  }

  void _decor(Canvas c, Offset o, ZoneStyle s, Random r) {
    final k = r.nextInt(10);
    final z = 0.85 + r.nextDouble() * 0.4;
    c.save();
    c.translate(o.dx, o.dy);
    c.scale(z);
    _item(c, s, r, k);
    c.restore();
  }

  /// 장식 하나. k(0~9)가 작을수록 그 지역을 대표하는 큰 장식.
  void _item(Canvas c, ZoneStyle s, Random r, int k) {
    // 물·하늘에 뜬 것과 납작한 것은 그림자가 없다.
    final flat = switch (s.kind) {
      ZoneKind.lake || ZoneKind.cloud => true,
      ZoneKind.meadow => k >= 5,
      ZoneKind.coral => k >= 5,
      ZoneKind.night => k == 3 || k == 4,
      ZoneKind.lava => k >= 4 && k < 7,
      _ => false,
    };
    if (!flat) {
      final y = switch (s.kind) {
        ZoneKind.forest => k < 6 ? 25.0 : 12.0,
        ZoneKind.night => k >= 5 && k < 8 ? 25.0 : 12.0,
        ZoneKind.ice => k >= 4 && k < 7 ? 25.0 : 12.0,
        ZoneKind.autumn => k < 6 ? 25.0 : 11.0,
        _ => 15.0,
      };
      groundShadow(c, 42, y: y, alpha: 0.13);
    }
    switch (s.kind) {
      case ZoneKind.meadow:
        k < 5
            ? _bush(c, s.a, s.b)
            : k < 8
                ? _flower(c, r)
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
  }

  static Paint _f(Color c) => Paint()..color = c;

  void _flower(Canvas c, Random r) {
    const colors = [Color(0xFFFFFFFF), Color(0xFFFDE68A), Color(0xFFFBCFE8)];
    for (final o in const [Offset(-9, 2), Offset(5, -5), Offset(10, 7)]) {
      final col = colors[r.nextInt(3)];
      for (var a = 0; a < 5; a++) {
        c.drawCircle(
          o + Offset(cos(a * 1.257), sin(a * 1.257)) * 3.4,
          2.6,
          _f(col),
        );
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
      const Offset(-4, -9),
      3.5,
      _f(Colors.white.withValues(alpha: 0.35)),
    );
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
        const Rect.fromLTWH(-4, 14, 8, 12),
        const Radius.circular(3),
      ),
      _f(const Color(0xFF7C5A43)),
    );
    for (final (y, w, col) in [
      (18.0, 19.0, b),
      (4.0, 16.0, a),
      (-10.0, 12.0, a),
    ]) {
      c.drawPath(
        Path()
          ..moveTo(0, y - 24)
          ..lineTo(w, y)
          ..quadraticBezierTo(0, y + 5, -w, y)
          ..close(),
        _f(col),
      );
    }
  }

  void _tree(Canvas c, Color a) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, 4, 8, 22),
        const Radius.circular(3),
      ),
      _f(const Color(0xFF8B5E3C)),
    );
    c.drawCircle(
      const Offset(0, -3),
      18,
      _f(Color.lerp(a, Colors.black, 0.14)!),
    );
    c.drawCircle(const Offset(-1, -8), 17, _f(a));
    c.drawCircle(
      const Offset(-5, -12),
      5,
      _f(Colors.white.withValues(alpha: 0.28)),
    );
  }

  void _mushroom(Canvas c) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, -1, 10, 13),
        const Radius.circular(4),
      ),
      _f(const Color(0xFFFFF7ED)),
    );
    c.drawArc(
      const Rect.fromLTWH(-13, -13, 26, 26),
      pi,
      pi,
      true,
      _f(const Color(0xFFF87171)),
    );
    for (final o in const [Offset(-5, -5), Offset(3, -8), Offset(7, -3)]) {
      c.drawCircle(o, 2, _f(Colors.white));
    }
  }

  void _rock(Canvas c, Color a, Color b) {
    c.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(-17, -8, 34, 20),
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(18),
        bottomLeft: const Radius.circular(6),
        bottomRight: const Radius.circular(6),
      ),
      _f(b),
    );
    c.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(-17, -10, 28, 17),
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(14),
        bottomRight: const Radius.circular(12),
      ),
      _f(a),
    );
  }

  void _lily(Canvas c, Color a, Color? flower) {
    c.drawArc(
      const Rect.fromLTWH(-19, -9, 38, 22),
      0.5,
      pi * 2 - 0.7,
      true,
      _f(a),
    );
    if (flower != null) {
      for (var k = 0; k < 5; k++) {
        c.drawCircle(
          Offset(-3 + cos(k * 1.257) * 5, -3 + sin(k * 1.257) * 4),
          4,
          _f(flower),
        );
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
      p,
    );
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
          center: Offset(x, -12 - (x == 0 ? 6 : 0)),
          width: 6,
          height: 13,
        ),
        _f(const Color(0xFF9A6B4A)),
      );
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
    c.drawArc(
      const Rect.fromLTWH(-28, -10, 56, 30),
      pi,
      pi,
      true,
      _f(b.withValues(alpha: 0.35)),
    );
    c.drawArc(const Rect.fromLTWH(-16, -4, 44, 18), pi, pi, true, _f(a));
  }

  void _crystal(Canvas c, Color a) {
    for (final (x, h, w) in const [
      (-9.0, 18.0, 7.0),
      (8.0, 15.0, 6.0),
      (0.0, 30.0, 9.0),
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
        _f(Colors.white.withValues(alpha: 0.28)),
      );
    }
  }

  void _puff(Canvas c, Color a) {
    c.drawOval(
      const Rect.fromLTWH(-24, 4, 48, 14),
      _f(const Color(0xFFB3C8F2)),
    );
    c.drawCircle(const Offset(-11, 2), 11, _f(a));
    c.drawCircle(const Offset(11, 3), 10, _f(a));
    c.drawCircle(const Offset(0, -5), 14, _f(a));
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-22, 1, 44, 13),
        const Radius.circular(7),
      ),
      _f(a),
    );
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
          ..strokeWidth = 6,
      );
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
      (Offset(-2, -13), 3.5),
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
      _f(const Color(0xFF7A3F4E)),
    );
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
      _f(a),
    );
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
      ..cubicTo(
        size.width / 2,
        first.dy + 90,
        first.dx,
        first.dy + 90,
        first.dx,
        first.dy,
      );
    final rest = map.road(reached, map.count - 1.0);
    canvas.drawPath(rest, pen(Colors.white.withValues(alpha: 0.38), 34));
    // 남은 길의 점선.
    for (var t = reached + 0.3; t < map.count - 1; t += 0.2) {
      if ((t - t.round()).abs() < 0.28) continue;
      canvas.drawCircle(
        map.along(t),
        4,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
    }
    final done = map.road(0, reached)..addPath(start, Offset.zero);
    canvas.drawPath(
      done.shift(const Offset(0, 11)),
      pen(const Color(0xFF0B2B3A).withValues(alpha: 0.12), 46),
    );
    canvas.drawPath(
      done.shift(const Offset(0, 6)),
      pen(const Color(0xFFD9B678), 42),
    );
    canvas.drawPath(done, pen(const Color(0xFFF3DDAA), 42));
    canvas.drawPath(done, pen(const Color(0xFFFFF1CF), 34));
    final pebble = Paint()..color = const Color(0xFFF0D9A8);
    for (var t = 0.25; t < reached; t += 0.125) {
      if ((t - t.round()).abs() < 0.2) continue;
      if (_isBridge(t)) continue;
      final side = (t * 8).round().isEven ? 9.0 : -9.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: map.along(t) + Offset(side, 0),
          width: 9,
          height: 6,
        ),
        pebble,
      );
    }
    _bridges(canvas, pen);
  }

  /// 물 위의 지역은 자갈길 대신 나무다리.
  bool _isBridge(double t) {
    const n = MapLayout.perZone;
    if (t % n > n - 1) return false; // 지역 사이는 땅
    final k = zoneStyles[(t ~/ n) % zoneStyles.length].kind;
    return k == ZoneKind.lake || k == ZoneKind.coral;
  }

  void _bridges(Canvas canvas, Paint Function(Color, double) pen) {
    for (var z = 0; z < map.zones; z++) {
      final from = z * MapLayout.perZone.toDouble();
      final to = min(from + MapLayout.perZone - 1, reached);
      if (to <= from || !_isBridge(from)) continue;
      final path = map.road(from, to);
      canvas.drawPath(
        path.shift(const Offset(0, 6)),
        pen(const Color(0xFF8A5A38), 42),
      );
      canvas.drawPath(path, pen(const Color(0xFFD9A066), 42));
      // 널빤지 사이 틈과 양쪽 난간.
      for (final m in path.computeMetrics()) {
        for (var d = 6.0; d < m.length; d += 13) {
          final tan = m.getTangentForOffset(d)!;
          final side = Offset(-tan.vector.dy, tan.vector.dx) * 19;
          canvas.drawLine(
            tan.position - side,
            tan.position + side,
            pen(const Color(0xFFB57B48), 2.4),
          );
        }
        for (final s in const [-19.0, 19.0]) {
          final rail = Path();
          for (var d = 0.0; d <= m.length; d += 6) {
            final tan = m.getTangentForOffset(d)!;
            final p = tan.position + Offset(-tan.vector.dy, tan.vector.dx) * s;
            d == 0 ? rail.moveTo(p.dx, p.dy) : rail.lineTo(p.dx, p.dy);
          }
          canvas.drawPath(rail, pen(const Color(0xFFF1C78E), 4));
        }
      }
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
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, h * 0.5, w, h * 0.5),
          Radius.circular(h * 0.25),
        ),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.33, h * 0.5), radius: h * 0.36),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.6, h * 0.44), radius: h * 0.44),
      );
    canvas.drawPath(path, Paint()..color = color);
  }
}
