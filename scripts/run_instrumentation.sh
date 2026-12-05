#!/usr/bin/env bash
set -euo pipefail
artifact_dir=${1:?expected a directory with app.apk and tests.apk}
adb install -r -t "$artifact_dir/app.apk"
adb install -r -t "$artifact_dir/tests.apk"
report=$(mktemp)
# Stream diagnostics while the device is reachable, including abrupt emulator exits.
adb logcat -v brief -s flutter:E AndroidRuntime:E TestRunner:I &
logcat_pid=$!
trap 'kill "$logcat_pid" 2>/dev/null || true; rm -f "$report"' EXIT
timeout 240 adb shell am instrument -w -e class app.svoido.android.MainActivityTest \
  app.svoido.android.test/androidx.test.runner.AndroidJUnitRunner | tr -d '\r' | tee "$report"
# Android can return exit code zero even when the instrumentation failed.
grep -Eq '^OK \([1-9][0-9]* tests?\)' "$report"
