/// 랭킹 닉네임에 쓸 수 없는 말. 흔한 욕설·비하·성적인 말만 막고,
/// 빠져나간 것은 신고와 콘솔에서 지우는 것으로 처리한다.
const _bad = [
  '시발', '씨발', '씨팔', 'ㅅㅂ', 'ㅆㅂ', '병신', 'ㅂㅅ', '지랄', '개새끼', '새끼', //
  '좆', '존나', '썅', '창녀', '걸레년', '미친년', '미친놈', '느금마', '니애미', '엠창',
  '섹스', '자지', '보지', '강간', '야동', '한남충', '김치녀', '홍어', '짱깨', '쪽바리',
  'fuck', 'shit', 'bitch', 'cunt', 'nigger', 'nigga', 'faggot', 'whore', 'slut',
  'porn', 'penis', 'vagina', 'hitler', 'asshole', 'pussy',
];

/// 띄어쓰기·밑줄·숫자를 끼워 넣은 것도 잡는다.
bool hasBadWord(String name) {
  final n = name.toLowerCase().replaceAll(RegExp(r'[\s_0-9]'), '');
  return _bad.any(n.contains);
}
