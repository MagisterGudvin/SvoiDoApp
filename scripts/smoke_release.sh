#!/usr/bin/env bash
# Fresh English-language emulator only. Never interact with an existing install.
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$(adb get-serialno)" == emulator-* ]]
pkg=app.svoido.android
if [[ "${2:-}" == --upgrade ]]; then
  adb shell dumpsys package "$pkg" > "$RUNNER_TEMP/previous-install.txt"
  grep -Eq 'versionCode=31 ' "$RUNNER_TEMP/previous-install.txt"
  adb install -r "${1:?signed release APK}"
  adb shell dumpsys package "$pkg" > "$RUNNER_TEMP/upgraded-install.txt"
  version=$(awk '/^version:/ {print $2}' pubspec.yaml)
  grep -F "versionCode=${version#*+} " "$RUNNER_TEMP/upgraded-install.txt"
else
  adb install "${1:?signed release APK}"
fi
adb logcat -c
diagnose() {
  adb logcat -d -b crash
  adb logcat -d -s flutter FlutterJNI FlutterLoader AndroidRuntime libc DEBUG | tail -160
  adb shell dumpsys activity activities | grep -E 'ResumedActivity|topResumedActivity' || true
}
trap diagnose ERR
for attempt in 1 2; do
  adb shell am force-stop "$pkg"
  adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$pkg/.MainActivity"
  sleep 5
  adb shell pidof "$pkg"
  for retry in 1 2 3; do
    adb shell uiautomator dump /data/local/tmp/start.xml
    adb exec-out cat /data/local/tmp/start.xml > "$RUNNER_TEMP/start.xml"
    if grep -Fiq 'Get started' "$RUNNER_TEMP/start.xml"; then break; fi
    sleep 2
  done
  grep -Fiq 'Get started' "$RUNNER_TEMP/start.xml" || { head -c 2000 "$RUNNER_TEMP/start.xml"; false; }
  echo "Welcome screen visible on launch $attempt"
done
