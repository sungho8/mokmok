import '../core/lang.dart';
import 'package:flutter/material.dart';

/// 디자인 캔버스(그린 · 라이트) 토큰.
class C {
  static const bg = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF3F4F6);
  static const cell = Color(0xFFFFFFFF);
  static const text = Color(0xFF111827);
  static const muted = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);
  static const primary = Color(0xFF34D399);
  static const onPrimary = Color(0xFF0B1220);
  static const primaryInk = Color(0xFF047857);
  static const primarySoft = Color(0xFFD1FAE5);
  static const rival = Color(0xFFFB923C);
  static const rivalSoft = Color(0xFFFED7AA);
  static const rivalInk = Color(0xFFC2410C);
  static const line = Color(0xFFFDE68A);
  static const gold = Color(0xFFFBBF24);
  static const danger = Color(0xFFB91C1C);

  /// 밤 무대(정산·스테이지 시작 배너·돌 카드) 남색.
  static const night = Color(0xFF1B2A4E);
  static const nightText = Color(0xFFC7CCE8);

  static const tier = {
    1: Color(0xFF9CA3AF),
    2: Color(0xFF0EA5E9),
    3: Color(0xFFA855F7),
    4: Color(0xFFF59E0B),
  };

  /// 등급 이름.
  static String tierName(int tier) => switch (tier) {
        1 => L('일반', 'Common'),
        2 => L('고급', 'Fine'),
        3 => L('희귀', 'Rare'),
        _ => L('전설', 'Legend'),
      };
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Pretendard',
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.primary,
      primary: C.primary,
      onPrimary: C.onPrimary,
      surface: C.bg,
    ),
    splashFactory: InkRipple.splashFactory,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.text, displayColor: C.text),
  );
}

const tabular = [FontFeature.tabularFigures()];

TextStyle ts(double size,
        {FontWeight w = FontWeight.w700, Color c = C.text, double? h}) =>
    TextStyle(
        fontSize: size,
        fontWeight: w,
        color: c,
        height: h,
        fontFeatures: tabular,
        fontFamily: 'Pretendard');
