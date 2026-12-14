#!/usr/bin/env bash
# Only run on the disposable CI emulator before installing the test runner.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" = true ]]
[[ "$(adb get-serialno)" == emulator-* ]]
package=app.svoido.android
adb install -r -t "${1:?expected a debug APK}"
launch() {
  adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER \
    -n "$package/.MainActivity" "$@" | tr -d '\r' | tee "$report"
  grep -qx 'Status: ok' "$report"
  # Allow Flutter to settle before sampling memory or leaving the activity.
  sleep 2
  adb shell pidof "$package"
}
report=$(mktemp)
trap 'rm -f "$report"' EXIT
for run in 1 2 3; do
  echo "Launch sample $run"
  adb shell am force-stop "$package"
  launch
  adb shell dumpsys meminfo "$package" | grep 'TOTAL PSS'
  adb shell input keyevent KEYCODE_HOME
  sleep 1
  launch
  # Recreate the activity in the running process. Record the OS classification.
  launch -f 0x10008000
done
adb shell am force-stop "$package"
