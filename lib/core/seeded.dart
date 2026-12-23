import 'dart:math';

const _mask = 0xFFFFFFFF;

/// 어느 기기·브라우저에서나 같은 순서가 나오는 난수 (xorshift32).
/// Dart 기본 Random은 버전이 바뀌면 순서가 달라질 수 있어, 모두가 같은 판을 받는
/// '오늘의 판'에는 이것을 쓴다. 웹(53비트 정수)에서도 같도록 곱셈을 쓰지 않는다.
class SeededRandom implements Random {
  SeededRandom(int seed) : _s = seed & _mask {
    if (_s == 0) _s = 0x9E3779B9;
    for (var k = 0; k < 8; k++) {
      _next();
    }
  }
  int _s;

  int _next() {
    var x = _s;
    x ^= (x << 13) & _mask;
    x ^= x >> 17;
    x ^= (x << 5) & _mask;
    return _s = x & _mask;
  }

  @override
  int nextInt(int max) => _next() % max;

  @override
  double nextDouble() => _next() / 4294967296.0;

  @override
  bool nextBool() => _next() & 1 == 1;
}

/// 숫자 여러 개를 섞어 시드 하나로.
int mixSeed(Iterable<int> parts) {
  var h = 0x2545F491;
  for (final p in parts) {
    h ^= ((p & _mask) + 0x9E3779B9 + ((h << 6) & _mask) + (h >> 2)) & _mask;
    h = h & _mask;
  }
  return h;
}

/// 섞은 새 목록. List.shuffle의 구현이 바뀌어도 결과가 같다.
List<T> seededShuffle<T>(Iterable<T> items, Random rng) {
  final l = items.toList();
  for (var i = l.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final t = l[i];
    l[i] = l[j];
    l[j] = t;
  }
  return l;
}
