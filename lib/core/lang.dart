import 'l10n/ja.dart';

/// 화면 언어 하나. 언어를 더하는 법 (예: 중국어):
/// 1. `dart run tool/l10n.dart zh` → lib/core/l10n/zh.dart 에 빈 번역표가 생긴다
/// 2. 표를 채우고 아래 [AppLang.all]에 `AppLang('zh', zhWords)`를 넣는다
/// 3. ios/Runner/Info.plist의 CFBundleLocalizations에 코드 추가
/// 빠진 문구는 화면에 영어로 나오고, test/l10n_test.dart가 알려 준다.
class AppLang {
  const AppLang(this.code, [this.words = const {}]);

  /// ISO 639 언어 코드.
  final String code;

  /// 한국어 문구 → 번역. 한국어와 영어는 코드에 바로 적혀 있어 비어 있다.
  final Map<String, String> words;

  static const ko = AppLang('ko');
  static const en = AppLang('en');
  static const ja = AppLang('ja', jaWords);
  static const all = [ko, en, ja];
}

class Lang {
  /// 앱을 켤 때 한 번 정한다 (돌·유물·스테이지 문구는 처음 쓸 때 굳는다).
  static AppLang now = AppLang.ko;

  /// 기기에 설정된 언어를 앞에서부터 보고 처음 맞는 것. 없으면 영어.
  static AppLang pick(Iterable<String> codes) {
    for (final code in codes) {
      for (final l in AppLang.all) {
        if (l.code == code) return l;
      }
    }
    return AppLang.en;
  }
}

/// 두 언어 문구를 나란히 적는다: L('도전', 'Play')
/// 값은 {0}, {1}로 넣는다: L('{0}판 뒤', 'In {0}', [left])
/// (문구 안에 $를 쓰면 번역표에서 찾을 수 없다)
// ignore: non_constant_identifier_names
String L(String ko, String en, [List<Object> args = const []]) {
  final l = Lang.now;
  final word = l.words[ko] ?? '';
  final s = identical(l, AppLang.ko)
      ? ko
      : word.isEmpty
          ? en
          : word;
  return args.isEmpty
      ? s
      : s.replaceAllMapped(_slot, (m) => '${args[int.parse(m[1]!)]}');
}

final _slot = RegExp(r'\{(\d)\}');
