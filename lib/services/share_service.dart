import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../core/lang.dart';
import 'storage.dart';

const kPlayUrl = 'https://mokmok-proto.web.app';

/// 공유 글: 제목 · 점수 · 끝난 판을 그대로 옮긴 이모지 격자 · 주소.
String shareText(Progress p) {
  final stars = '★' * p.dailyStars + '☆' * (3 - p.dailyStars);
  final grid = StringBuffer();
  for (var i = 0; i < p.dailyBoard.length; i++) {
    if (i > 0 && i % p.dailyBoardWidth == 0) grid.write('\n');
    grid.write(switch (p.dailyBoard[i]) {
      'M' => '🟡',
      'm' => '🟢',
      'r' => '🟠',
      'x' => '⬛',
      _ => '⬜',
    });
  }
  final streak = p.dailyStreak >= 2
      ? L(' · ${p.dailyStreak}일 연속', ' · ${p.dailyStreak}-day streak')
      : '';
  return '${L('목목 오늘의 판', 'MokMok Daily')} #${p.dailyDay}\n'
      '${L('${p.dailyScore}점', '${p.dailyScore} pts')} $stars$streak\n'
      '$grid\n$kPlayUrl';
}

enum ShareOutcome { shared, copied, failed }

/// 카드 그림과 글을 함께 보낸다. 공유 창이 없는 브라우저면 글을 복사한다.
Future<ShareOutcome> shareDaily(Progress p, GlobalKey card) async {
  final text = shareText(p);
  try {
    final box = card.currentContext!.findRenderObject()! as RenderBox;
    final image = await (box as RenderRepaintBoundary).toImage(pixelRatio: 3);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final r = await SharePlus.instance.share(ShareParams(
      text: text,
      files: [
        XFile.fromData(png!.buffer.asUint8List(),
            mimeType: 'image/png', name: 'mokmok-${p.dailyDay}.png')
      ],
      fileNameOverrides: ['mokmok-${p.dailyDay}.png'],
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
    ));
    if (r.status != ShareResultStatus.unavailable) return ShareOutcome.shared;
  } catch (_) {
    // 공유 창을 못 띄우면 아래에서 복사로.
  }
  return copyDaily(p);
}

Future<ShareOutcome> copyDaily(Progress p) async {
  try {
    await Clipboard.setData(ClipboardData(text: shareText(p)));
    return ShareOutcome.copied;
  } catch (_) {
    return ShareOutcome.failed;
  }
}
