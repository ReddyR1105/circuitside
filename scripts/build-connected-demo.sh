#!/bin/sh
set -eu
# Run from any directory; use CIRCUITSIDE_FLUTTER=/path/to/flutter if needed.
cd "$(dirname "$0")/.."
flutter_bin="${CIRCUITSIDE_FLUTTER:-flutter}"
"$flutter_bin" --version
"$flutter_bin" pub get
"$flutter_bin" analyze
"$flutter_bin" test --reporter expanded
# Synthetic Android-format key; only supplied to the demo-circuitside emulator build.
emulator_key=$(printf 'AIza%035d' 0 | tr '0' 'A')
"$flutter_bin" build apk --debug \
  --dart-define=FIREBASE_PROJECT_ID=demo-circuitside \
  "--dart-define=FIREBASE_API_KEY=$emulator_key" \
  --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2 \
  --dart-define=FIREBASE_STORAGE_BUCKET=demo-circuitside.appspot.com
printf '\nSource commit: '
git rev-parse HEAD
shasum -a 256 build/app/outputs/flutter-apk/app-debug.apk
