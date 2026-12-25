#!/bin/bash
# App Store에 올릴 ipa 빌드 (맥에서만). 랭킹 키는 저장소에 두지 않고 Firebase에서 읽는다.
#   tool/build_ios.sh 2      빌드 번호 2로 (올릴 때마다 1씩 키운다)
#   tool/build_ios.sh sim    서명 없이 시뮬레이터용으로만
set -euo pipefail
cd "$(dirname "$0")/.."
PROJECT=mokmok-proto
FLUTTER="$HOME/fvm/versions/$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)/bin/flutter"
[ -x "$FLUTTER" ] || FLUTTER=flutter
if [ "${1:-}" != sim ] && ! [[ "${1:-}" =~ ^[0-9]+$ ]]; then
  echo "빌드 번호를 적어 주세요. 예: tool/build_ios.sh 2"; exit 1
fi
APP=$(firebase apps:list WEB --project $PROJECT --json | grep -oE '1:[0-9]+:web:[0-9a-f]+' | head -1)
KEY=$(firebase apps:sdkconfig WEB "$APP" --project $PROJECT | grep -oE 'AIza[0-9A-Za-z_-]+' | head -1)
[ -n "$KEY" ] || { echo "랭킹 키를 못 읽었어요. firebase login 상태를 확인하세요."; exit 1; }
if [ "$1" = sim ]; then
  "$FLUTTER" build ios --simulator --debug --dart-define=FIREBASE_API_KEY="$KEY"
else
  "$FLUTTER" build ipa --release --build-number="$1" --dart-define=FIREBASE_API_KEY="$KEY"
  echo "build/ios/ipa/*.ipa 를 Transporter 앱으로 올리세요."
fi
