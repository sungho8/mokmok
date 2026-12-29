import '../../core/lang.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../services/sfx.dart';
import '../theme.dart';

/// 모바일 세로 화면 기준. 데스크톱 브라우저에서는 가운데 430px 폭으로.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame(
      {super.key, required this.child, this.color = C.bg, this.full = false});
  final Widget child;

  /// 안전 영역(상태 표시줄 등)까지 채운다.
  final bool full;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: color,
      child: SafeArea(
        top: !full,
        bottom: !full,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 화면이 [minHeight]보다 작으면 스크롤된다.
/// 자식에게는 늘 max(화면 높이, minHeight)를 꽉 찬 높이로 주므로
/// 자식 안의 Spacer/Expanded가 그대로 동작한다 (작은 화면에선 0으로 줄어듦).
class FillScroll extends StatelessWidget {
  const FillScroll({super.key, required this.minHeight, required this.child});
  final double minHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final h = max(box.maxHeight, minHeight);
      return SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: SizedBox(height: h, child: child),
      );
    });
  }
}

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onTap,
    this.primary = true,
    this.dark = false,
    this.height = 56,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool dark;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? C.text : (primary ? C.primary : C.surface);
    final fg = dark ? Colors.white : (primary ? C.onPrimary : C.text);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap == null
              ? null
              : () {
                  Fx.I.play(Snd.tap);
                  Fx.I.buzz(Buzz.tick);
                  onTap!();
                },
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(width: 8),
                ],
                Text(label, style: ts(17, w: FontWeight.w800, c: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text,
      {super.key, this.bg = C.surface, this.fg = C.text, this.size = 13});
  final String text;
  final Color bg;
  final Color fg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: ts(size, c: fg)),
    );
  }
}

/// 위로 살짝 튀어오르며 나타나는 효과.
class PopIn extends StatelessWidget {
  const PopIn(
      {super.key, required this.child, this.delayMs = 0, this.from = 0.6});
  final Widget child;
  final int delayMs;
  final double from;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delayMs),
      curve: Interval(delayMs / (380 + delayMs), 1, curve: Curves.easeOutBack),
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: from + (1 - from) * t, child: child),
      ),
      child: child,
    );
  }
}

/// 소리 · 음악 · 진동 켜고 끄기 (홈, 일시정지에서 사용).
class FxToggles extends StatelessWidget {
  const FxToggles({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Fx.I,
      builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
        _btn(
            Fx.I.sound ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            Fx.I.sound ? L('소리 끄기', 'Sound off') : L('소리 켜기', 'Sound on'),
            Fx.I.sound,
            Fx.I.toggleSound),
        const SizedBox(width: 8),
        _btn(
            Fx.I.music ? Icons.music_note_rounded : Icons.music_off_rounded,
            Fx.I.music ? L('음악 끄기', 'Music off') : L('음악 켜기', 'Music on'),
            Fx.I.music,
            Fx.I.toggleMusic),
        const SizedBox(width: 8),
        _btn(
            Fx.I.haptics ? Icons.vibration_rounded : Icons.mobile_off_rounded,
            Fx.I.haptics
                ? L('진동 끄기', 'Vibration off')
                : L('진동 켜기', 'Vibration on'),
            Fx.I.haptics,
            Fx.I.toggleHaptics),
      ]),
    );
  }

  Widget _btn(IconData icon, String label, bool on, VoidCallback onTap) =>
      Semantics(
        label: label,
        button: true,
        child: Material(
          color: C.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 40,
              child: Icon(icon, size: 20, color: on ? C.text : C.muted),
            ),
          ),
        ),
      );
}
