#!/bin/bash
# Android 릴리스 빌드. 랭킹 키는 저장소에 두지 않고 Firebase에서 읽는다.
#   tool/build_android.sh               APK
#   tool/build_android.sh appbundle     스토어용 AAB
#   뒤에 붙인 옵션은 flutter build로 넘어간다 (예: apk --target-platform android-arm64)
set -euo pipefail
cd "$(dirname "$0")/.."
PROJECT=mokmok-proto
FLUTTER="$HOME/fvm/versions/$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)/bin/flutter"
[ -x "$FLUTTER" ] || FLUTTER=flutter
TARGET="${1:-apk}"
[ $# -eq 0 ] || shift
APP=$(firebase apps:list WEB --project $PROJECT --json | grep -oE '1:[0-9]+:web:[0-9a-f]+' | head -1)
KEY=$(firebase apps:sdkconfig WEB "$APP" --project $PROJECT | grep -oE 'AIza[0-9A-Za-z_-]+' | head -1)
[ -n "$KEY" ] || { echo "랭킹 키를 못 읽었어요. firebase login 상태를 확인하세요."; exit 1; }
"$FLUTTER" build "$TARGET" --release --dart-define=FIREBASE_API_KEY="$KEY" "$@"
