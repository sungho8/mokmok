// 번역할 문구 모으기.
//   dart run tool/l10n.dart        문구 수와 언어마다 빠진 수
//   dart run tool/l10n.dart ja     lib/core/l10n/ja.dart 를 만들거나, 빠진 문구만 빈칸으로 더한다
import 'dart:io';

import 'package:mokmok/core/lang.dart';

/// lib의 L() 문구: 한국어 → 영어. 읽을 수 없는 호출은 [bad]에.
({Map<String, String> words, List<String> bad}) scanWords() {
  const lit = r"""(?:'(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")""";
  final call = RegExp(r'(?<![\w.])L\(');
  final args = RegExp('\\s*($lit(?:\\s*$lit)*)\\s*,\\s*($lit(?:\\s*$lit)*)');
  String text(String src) => RegExp(lit)
      .allMatches(src)
      .map((m) => m[0]!.substring(1, m[0]!.length - 1))
      .join()
      .replaceAll(r"\'", "'")
      .replaceAll(r'\"', '"')
      .replaceAll(r'\n', '\n');
  final words = <String, String>{};
  final bad = <String>[];
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) =>
          f.path.endsWith('.dart') &&
          !f.path.endsWith('core/lang.dart') &&
          !f.path.contains('l10n/'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final src = f.readAsStringSync();
    for (final m in call.allMatches(src)) {
      final a = args.matchAsPrefix(src, m.end);
      if (a == null || a[0]!.contains(r'$')) {
        final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
        bad.add('${f.path}:$line');
      } else {
        final ko = text(a[1]!);
        // L('', '#en') 처럼 한국어가 빈 것은 번역할 말이 아니다.
        if (ko.isNotEmpty) words.putIfAbsent(ko, () => text(a[2]!));
      }
    }
  }
  return (words: words, bad: bad);
}

/// {0} 같은 자리들.
Set<String> slots(String s) =>
    {for (final m in RegExp(r'\{\d\}').allMatches(s)) m[0]!};

String _quote(String s) =>
    "'${s.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll('\n', r'\n').replaceAll(r'$', r'\$')}'";

void main(List<String> argv) {
  final (:words, :bad) = scanWords();
  for (final b in bad) {
    stderr.writeln('읽을 수 없는 문구 (\$ 대신 {0}을 쓰세요): $b');
  }
  if (argv.isEmpty) {
    print('문구 ${words.length}개');
    for (final l in AppLang.all.skip(2)) {
      final left = words.keys.where((k) => (l.words[k] ?? '').isEmpty).length;
      print('${l.code}: 빠진 문구 $left개');
    }
    return;
  }
  final code = argv.first;
  final file = File('lib/core/l10n/$code.dart');
  final known = [
    for (final l in AppLang.all)
      if (l.code == code) l.words
  ];
  // 이미 있는 표를 앱에 연결하기 전에 다시 만들면 채운 내용이 사라진다.
  if (file.existsSync() && known.isEmpty) {
    stderr.writeln('${file.path} 가 이미 있어요. AppLang.all에 먼저 넣어 주세요.');
    exit(1);
  }
  final old = known.isEmpty ? const <String, String>{} : known.first;
  final out = StringBuffer('/// 한국어 문구 → 번역. 위 줄 주석은 영어 문구.\n'
      '/// 빠진 문구 더하기: dart run tool/l10n.dart $code\n'
      'const ${code}Words = <String, String>{\n');
  words.forEach((ko, en) {
    out.writeln('  // ${en.replaceAll('\n', r'\n')}');
    out.writeln('  ${_quote(ko)}: ${_quote(old[ko] ?? '')},');
  });
  out.writeln('};');
  file.createSync(recursive: true);
  file.writeAsStringSync('$out');
  print('${file.path}: ${words.length}개 중 '
      '${words.keys.where((k) => (old[k] ?? '').isEmpty).length}개 비어 있음');
}
