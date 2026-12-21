set -eu
cd "$(dirname "$0")/.."
fixture=test/assets/assets/sqlite3.wasm
mkdir -p "$(dirname "$fixture")"
if [ ! -e "$fixture" ]; then
  cp assets/sqlite3.wasm "$fixture"
  trap 'rm -f "$fixture"' EXIT
fi
cmp assets/sqlite3.wasm "$fixture"
flutter test --no-pub --platform chrome --reporter expanded test/card_library_test.dart test/phase_one_test.dart test/srs_test.dart test/card_speech_test.dart test/platform_test.dart test/performance_storage_browser.dart
