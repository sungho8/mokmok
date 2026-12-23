/// 화면 언어. 한국어가 아니면 모두 영어.
class Lang {
  static bool ko = true;
}

/// 두 언어 문구를 나란히 적는다: L('도전', 'Play')
// ignore: non_constant_identifier_names
String L(String ko, String en) => Lang.ko ? ko : en;
