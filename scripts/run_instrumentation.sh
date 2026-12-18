#!/usr/bin/env bash
set -euo pipefail
artifact_dir=${1:?expected a directory with app.apk and tests.apk}
adb install -r -t "$artifact_dir/app.apk"
adb install -r -t "$artifact_dir/tests.apk"
report=$(mktemp)
# Stream diagnostics while the device is reachable, including abrupt emulator exits.
adb logcat -v brief -s flutter:I ImeTracker:I AndroidRuntime:E TestRunner:I &
logcat_pid=$!
trap 'kill "$logcat_pid" 2>/dev/null || true; rm -f "$report"' EXIT
# The disposable emulator grants notifications only to the instrumentation build.
adb shell pm grant app.svoido.android android.permission.POST_NOTIFICATIONS
timeout 150 adb shell am instrument -w -e class app.svoido.android.ReminderTest,app.svoido.android.WallpaperTest,app.svoido.android.AccountTest,app.svoido.android.DocumentsTest,app.svoido.android.DayWidgetTest,app.svoido.android.TaskEntryTest,app.svoido.android.UpdateTest \
  app.svoido.android.test/androidx.test.runner.AndroidJUnitRunner | tr -d '\r' | tee "$report"
grep -Eq '^OK \(19 tests\)' "$report"
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
  mkdir -p widget-previews
  for theme in light dark; do
    adb exec-out run-as app.svoido.android cat "cache/widget-$theme.png" > "widget-previews/widget-$theme.png"
  done
fi
# The CI image may advertise a physical keyboard. Exercise the software IME
# with normal motion only on this disposable Android emulator.
if [[ "${GITHUB_ACTIONS:-}" == true && "$(adb get-serialno)" == emulator-* ]]; then
  adb shell settings put secure show_ime_with_hard_keyboard 1
  adb shell settings put global animator_duration_scale 1
  adb shell settings put global transition_animation_scale 1
  adb shell settings put global window_animation_scale 1
  adb shell settings get secure default_input_method
fi
timeout 240 adb shell am instrument -w -e class app.svoido.android.MainActivityTest \
  app.svoido.android.test/androidx.test.runner.AndroidJUnitRunner | tr -d '\r' | tee "$report"
# Android can return exit code zero even when the instrumentation failed.
grep -Eq '^OK \([1-9][0-9]* tests?\)' "$report"
