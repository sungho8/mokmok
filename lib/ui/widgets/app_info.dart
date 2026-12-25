import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/lang.dart';
import '../../services/play_log.dart';
import '../../services/rank_service.dart';
import '../../services/share_service.dart';
import '../theme.dart';

String get kPrivacyUrl => '$kPlayUrl/privacy.html${L('', '#en')}';
String get kSupportUrl => '$kPlayUrl/support.html${L('', '#en')}';

Future<void> openPage(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    // 브라우저를 못 띄우는 기기면 아무 일도 없다.
  }
}

/// '내 기록' 아래: 개인정보처리방침 · 문의 · 서버 기록 삭제.
class AppInfo extends StatefulWidget {
  const AppInfo({super.key});

  @override
  State<AppInfo> createState() => _AppInfoState();
}

enum _Delete { idle, ask, busy, done, failed }

class _AppInfoState extends State<AppInfo> {
  _Delete _state = _Delete.idle;

  Future<void> _delete() async {
    setState(() => _state = _Delete.busy);
    try {
      await PlayLog.I.deleteSent();
      await RankService.I.deleteMine();
      _state = _Delete.done;
    } catch (_) {
      _state = _Delete.failed;
    }
    if (mounted) setState(() {});
  }

  Widget _link(String label, VoidCallback onTap, {Color c = C.muted}) =>
      TextButton(
          onPressed: onTap,
          child: Text(label, textAlign: TextAlign.center, style: ts(14, c: c)));

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text,
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w400, c: C.muted, h: 1.4)),
      );

  @override
  Widget build(BuildContext context) => Column(children: [
        const Divider(height: 20, color: C.border),
        Wrap(alignment: WrapAlignment.center, children: [
          _link(L('개인정보처리방침', 'Privacy policy'), () => openPage(kPrivacyUrl)),
          _link(L('문의하기', 'Support'), () => openPage(kSupportUrl)),
          _link(
              L('오픈소스', 'Licenses'),
              () =>
                  showLicensePage(context: context, applicationName: 'MokMok')),
        ]),
        ...switch (_state) {
          _Delete.idle when RankService.I.hasAccount => [
              _link(L('서버 기록 모두 삭제', 'Delete my server data'),
                  () => setState(() => _state = _Delete.ask),
                  c: C.rivalInk),
            ],
          _Delete.idle => const <Widget>[],
          _Delete.ask => [
              _note(L('랭킹 닉네임·점수, 보낸 플레이 기록, 익명 계정을 지워요. 되돌릴 수 없어요.',
                  'This deletes your ranking name and scores, shared play history and anonymous account. It cannot be undone.')),
              Wrap(alignment: WrapAlignment.center, children: [
                _link(L('취소', 'Cancel'),
                    () => setState(() => _state = _Delete.idle)),
                _link(L('모두 삭제', 'Delete all'), _delete, c: C.rivalInk),
              ]),
            ],
          _Delete.busy => const [
              Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 3)))
            ],
          _Delete.done => [_note(L('모두 지웠어요', 'Everything was deleted'))],
          _Delete.failed => [
              _note(L('지우지 못했어요. 연결을 확인해 주세요',
                  'Could not delete. Check your connection')),
              _link(L('다시 시도', 'Retry'), _delete, c: C.rivalInk),
            ],
        },
      ]);
}
