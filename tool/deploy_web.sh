#!/bin/bash
# 웹 빌드 + 배포. 랭킹 키는 저장소에 두지 않고 Firebase에서 읽는다.
#   tool/deploy_web.sh          빌드하고 배포
#   tool/deploy_web.sh build    빌드만
set -euo pipefail
cd "$(dirname "$0")/.."
PROJECT=mokmok-proto
FLUTTER="$HOME/fvm/versions/$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)/bin/flutter"
[ -x "$FLUTTER" ] || FLUTTER=flutter
APP=$(firebase apps:list WEB --project $PROJECT --json | grep -oE '1:[0-9]+:web:[0-9a-f]+' | head -1)
KEY=$(firebase apps:sdkconfig WEB "$APP" --project $PROJECT | grep -oE 'AIza[0-9A-Za-z_-]+' | head -1)
[ -n "$KEY" ] || { echo "랭킹 키를 못 읽었어요. firebase login 상태를 확인하세요."; exit 1; }
"$FLUTTER" build web --release --dart-define=FIREBASE_API_KEY="$KEY"
[ "${1:-}" = build ] || firebase deploy --only hosting --project $PROJECT
