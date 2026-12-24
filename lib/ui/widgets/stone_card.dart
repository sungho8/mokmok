import '../../core/lang.dart';
import 'package:flutter/material.dart';

import '../../core/stones.dart';
import '../theme.dart';
import 'stone_view.dart';

/// 돌 모양·점선이 뜻하는 조건 (기획서 7장).
List<String> stoneTags(StoneDef d) => [
      switch (d.shape) {
        StoneShape.circle => d.badge == StoneBadge.none
            ? L('모든 줄', 'Any row')
            : L('조건부', 'Conditional'),
        StoneShape.triangle => L('3목 조건', '3-rows'),
        StoneShape.square => L('4목 조건', '4-rows'),
        StoneShape.pentagon => L('5목 조건', '5-rows'),
        StoneShape.multi => L('한 번에 2개', 'Places 2'),
        StoneShape.multi3 => L('한 번에 3개', 'Places 3'),
      },
      if (d.dashed) L('라이벌 돌 조건', 'Rival stones'),
    ];

/// 상점 돌을 길게 누르면 상점 칸에서 커지며 올라오는 카드.
Future<void> showStoneCard(BuildContext context, StoneKind kind,
        {VoidCallback? onPick, String? note}) =>
    showGameCard(
      context,
      Builder(
        builder: (ctx) => StoneCard(
          kind: kind,
          note: note,
          onPick: onPick == null
              ? null
              : () {
                  Navigator.pop(ctx);
                  onPick();
                },
        ),
      ),
    );

/// 돌·유물 카드를 어두운 배경 위로 띄운다.
Future<void> showGameCard(BuildContext context, Widget card) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: L('닫기', 'Close'),
    barrierColor: const Color(0xA0111827),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (ctx, _, __) => Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                card,
                const SizedBox(height: 14),
                Text(L('바깥을 탭하면 닫혀요', 'Tap outside to close'),
                    style: ts(13, w: FontWeight.w400, c: Colors.white70)),
              ],
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (_, a, __, child) {
      final v = Curves.easeOutBack.transform(a.value);
      return Opacity(
        opacity: a.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 220 * (1 - v)),
          child: Transform.scale(scale: 0.45 + 0.55 * v, child: child),
        ),
      );
    },
  );
}

class StoneCard extends StatefulWidget {
  const StoneCard({super.key, required this.kind, this.onPick, this.note});
  final StoneKind kind;

  /// 아래에 작게 덧붙이는 말 (사용 횟수 등).
  final String? note;
  final VoidCallback? onPick;

  @override
  State<StoneCard> createState() => _StoneCardState();
}

class _StoneCardState extends State<StoneCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 6000))
    ..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = stoneDefs[widget.kind]!;
    final tier = C.tier[d.tier]!;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: tier,
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [
            BoxShadow(
                color: Color(0x59000000), blurRadius: 40, offset: Offset(0, 20))
          ],
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            color: C.night,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                TierDots(d.tier),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: tier.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(C.tierName(d.tier),
                      style: ts(12, w: FontWeight.w800, c: Colors.white)),
                ),
              ]),
              const SizedBox(height: 6),
              SizedBox.square(
                dimension: 112,
                child: Stack(alignment: Alignment.center, children: [
                  RotationTransition(
                    turns: _a,
                    child: CustomPaint(
                      size: const Size.square(108),
                      painter: _Orbit(tier.withValues(alpha: 0.55)),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: tier.withValues(alpha: 0.55), blurRadius: 28)
                      ],
                    ),
                    child: StoneView(kind: widget.kind, size: 76, cut: C.night),
                  ),
                ]),
              ),
              const SizedBox(height: 6),
              Text(d.name, style: ts(26, w: FontWeight.w800, c: Colors.white)),
              const SizedBox(height: 6),
              Text(d.effect,
                  textAlign: TextAlign.center,
                  style: ts(16,
                      w: FontWeight.w400, c: const Color(0xFFE5E7EB), h: 1.5)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final t in stoneTags(d))
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(t,
                          style: ts(12, w: FontWeight.w400, c: C.nightText)),
                    ),
                ],
              ),
              if (widget.note != null) ...[
                const SizedBox(height: 12),
                Text(widget.note!, style: ts(13, c: C.nightText)),
              ],
              if (widget.onPick != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: Material(
                    color: C.primary,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: widget.onPick,
                      child: Center(
                        child: Text(L('이 돌 고르기', 'Pick this stone'),
                            style: ts(17,
                                w: FontWeight.w800,
                                c: const Color(0xFF064E3B))),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Orbit extends CustomPainter {
  _Orbit(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final r = size.width / 2;
    const n = 20;
    for (var k = 0; k < n; k++) {
      canvas.drawArc(Rect.fromCircle(center: Offset(r, r), radius: r - 1),
          k * 6.2832 / n, 6.2832 / n * 0.5, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Orbit old) => old.color != color;
}
