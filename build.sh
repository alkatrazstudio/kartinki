#!/usr/bin/env bash
set -e
cd "$(dirname -- "${BASH_SOURCE[0]}")"

export DASH__SUPPRESS_ANALYTICS=true

flutter config --enable-android
flutter clean
flutter pub get
dart run build_runner build
flutter analyze --no-pub
flutter build apk \
    --release \
    --dart-define=APP_BUILD_TIMESTAMP="$(date +%s)" \
    --dart-define=APP_GIT_HASH="$(git rev-parse HEAD)" \
    --split-debug-info=build/debug_info

echo "APK dir: $(pwd)/build/app/outputs/flutter-apk"
