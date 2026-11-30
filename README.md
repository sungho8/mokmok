# 목목 (MokMok) — 오목 퍼즐 로그라이크 프로토타입

매 턴 돌 3개 중 하나를 골라 두고, 판이 가득 차면 3목 이상 줄마다 점수가 터지는 퍼즐 로그라이크.

- 기획서: 노션 「목목(MokMok) — 게임 기획서」
- 디자인: Claude Design 캔버스 「목목(MokMok) 디자인」
- 테스트 URL: https://mokmok-proto.web.app

## 구조

```
lib/
  core/        순수 Dart 게임 로직 (Flutter 의존성 없음)
    board.dart      판, 칸 상태
    stones.dart     돌 정의 (프로토타입 9종)
    relics.dart     유물 5종
    scoring.dart    줄 판정, 점수 계산
    rival_ai.dart   라이벌 AI
    run.dart        스테이지, 상점, 런 진행
  game_controller.dart  화면 흐름
  services/storage.dart 급수·기록·해금 저장
  ui/          화면과 위젯
test/          점수 규칙 테스트
tool/simulate.dart     봇 시뮬레이션 (라운드 길이·목표 점수 튜닝)
```

## 실행

```bash
flutter pub get
flutter test
dart run tool/simulate.dart 200
flutter run -d chrome
```

## 배포 (Firebase Hosting)

```bash
flutter build web --release
firebase deploy --only hosting
```
