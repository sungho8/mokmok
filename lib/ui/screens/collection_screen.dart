import 'package:flutter/material.dart';

import '../../core/lang.dart';
import '../../core/relics.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../../services/sfx.dart';
import '../../services/storage.dart';
import '../theme.dart';
import '../widgets/relic_view.dart';
import '../widgets/stone_card.dart';
import '../widgets/stone_view.dart';

/// 컬렉션: 해금한 돌과 모은 유물.
/// 돌은 판을 끝낼 때마다 열리고, 유물은 판에서 한 번 고르면 모인다.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key, required this.c});
  final GameController c;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  bool _relics = false;

  Progress get p => widget.c.progress;

  /// 들어올 때 새로 열려 있던 것. 보는 동안에는 표시를 남겨 둔다.
  late final Set<String> _fresh = Set.of(p.newItems);

  @override
  void initState() {
    super.initState();
    _fresh; // 지우기 전에 담아 둔다
    // 유물만 새로 모았으면 유물부터 보여 준다.
    _relics = _fresh.isNotEmpty &&
        !_fresh.any((n) => StoneKind.values.any((k) => k.name == n));
    p.clearNew();
  }

  @override
  Widget build(BuildContext context) {
    final stones = p.pool.toSet();
    final got = _relics ? p.relicUses.length : stones.length;
    final all = _relics ? Relic.values.length : p.totalStoneKinds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            Semantics(
              label: L('뒤로', 'Back'),
              button: true,
              child: Material(
                color: C.surface,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Fx.I.play(Snd.tap);
                    widget.c.goHome();
                  },
                  child: const SizedBox.square(
                      dimension: 44,
                      child: Icon(Icons.arrow_back_rounded, size: 21)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(L('컬렉션', 'Collection'),
                  style: ts(22, w: FontWeight.w800)),
            ),
            Text('$got / $all', style: ts(17, w: FontWeight.w800)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: got / all,
              minHeight: 8,
              color: _relics ? C.tier[3] : C.primary,
              backgroundColor: C.border,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: C.surface, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              _tab(L('돌', 'Stones'), false),
              _tab(L('유물', 'Relics'), true),
            ]),
          ),
        ),
        Expanded(
          child: CustomScrollView(
            key: ValueKey(_relics),
            slivers: [
              if (_relics)
                for (final g in RelicGrade.values)
                  ..._section(
                    g.label,
                    gradeColor(g),
                    [
                      for (final r in Relic.values)
                        if (relicDefs[r]!.grade == g) r
                    ],
                    (r) => p.relicUses.containsKey(r.name),
                    _relicCell,
                  )
              else
                for (var t = 1; t <= 4; t++)
                  ..._section(
                    C.tierName(t),
                    C.tier[t]!,
                    [
                      for (final k in [...starterPool, ...unlockOrder])
                        if (stoneDefs[k]!.tier == t) k
                    ],
                    stones.contains,
                    _stoneCell,
                  ),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tab(String label, bool relics) {
    final on = _relics == relics;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (on) return;
            Fx.I.play(Snd.tap);
            setState(() => _relics = relics);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: [
                if (on)
                  const BoxShadow(
                      color: Color(0x1F111827),
                      blurRadius: 6,
                      offset: Offset(0, 2))
              ],
            ),
            child: Text(label,
                style: ts(15, w: FontWeight.w800, c: on ? C.text : C.muted)),
          ),
        ),
      ),
    );
  }

  List<Widget> _section<T>(String name, Color color, List<T> items,
      bool Function(T) open, Widget Function(T, bool) cell) {
    // 연 것부터 보여 준다 (순서는 그대로).
    final sorted = [...items.where(open), ...items.where((x) => !open(x))];
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        sliver: SliverToBoxAdapter(
          child: Row(children: [
            Container(
                width: 9,
                height: 9,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 7),
            Text(name, style: ts(16, w: FontWeight.w800)),
            const Spacer(),
            Text('${items.where(open).length} / ${items.length}',
                style: ts(13, c: C.muted)),
          ]),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisExtent: 96,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6),
          delegate: SliverChildListDelegate(
              [for (final x in sorted) cell(x, open(x))]),
        ),
      ),
    ];
  }

  /// 칸 하나: 그림 + 이름. 새로 열린 것은 금색 점.
  Widget _cell(
          {required Key key,
          required Widget icon,
          required String label,
          required bool open,
          required bool fresh,
          required VoidCallback onTap}) =>
      Semantics(
        key: key,
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: open ? C.surface : const Color(0xFFFAFAFB),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Fx.I.play(Snd.tap);
              onTap();
            },
            child: Stack(children: [
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 48, child: Center(child: icon)),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label,
                            style: ts(12,
                                w: open ? FontWeight.w700 : FontWeight.w400,
                                c: open ? C.text : C.muted)),
                      ),
                    ),
                  ],
                ),
              ),
              if (fresh)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                          color: C.gold, shape: BoxShape.circle)),
                ),
            ]),
          ),
        ),
      );

  Widget _locked(BoxShape shape) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
            color: C.border,
            shape: shape,
            borderRadius:
                shape == BoxShape.circle ? null : BorderRadius.circular(11)),
        child: const Icon(Icons.lock_rounded, size: 17, color: C.muted),
      );

  Widget _stoneCell(StoneKind k, bool open) {
    final left = p.gamesUntil(k);
    return _cell(
      key: ValueKey('stone-${k.name}'),
      icon: open
          ? StoneView(kind: k, size: 40, cut: C.surface)
          : _locked(BoxShape.circle),
      label: open ? stoneDefs[k]!.name : L('{0}판 뒤', 'In {0}', [left]),
      open: open,
      fresh: _fresh.contains(k.name),
      onTap: () => open
          ? showStoneCard(context, k, note: _used(p.stoneUses[k.name] ?? 0))
          : _hint(L('{0}판을 더 끝내면 열려요', 'Runs left to unlock: {0}', [left])),
    );
  }

  Widget _relicCell(Relic r, bool open) => _cell(
        key: ValueKey('relic-${r.name}'),
        icon: open ? RelicIcon(r, size: 42) : _locked(BoxShape.rectangle),
        label: open ? relicDefs[r]!.name : '???',
        open: open,
        fresh: _fresh.contains(r.name),
        onTap: () => open
            ? showGameCard(
                context, RelicCard(relic: r, note: _used(p.relicUses[r.name]!)))
            : _hint(L('판에서 고르면 모여요', 'Pick it in a run to collect it')),
      );

  String _used(int n) =>
      n == 0 ? L('아직 안 써 봤어요', 'Not used yet') : L('{0}번 사용', 'Used {0}×', [n]);

  void _hint(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text, style: ts(14, c: Colors.white)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1600),
      ));
  }
}
