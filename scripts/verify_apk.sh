#!/usr/bin/env bash
# Verify the installable debug package before instrumentation replaces it.
set -euo pipefail
cd "$(dirname "$0")/.."
apk=${1:-build/app/outputs/flutter-apk/app-debug.apk}
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Set ANDROID_HOME}}
tools=$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
version=$(awk '/^version:/ {print $2}' pubspec.yaml)
test -n "$version"
signature=$("$tools/apksigner" verify --verbose --print-certs "$apk")
printf '%s\n' "$signature"
# Validate both Yandex SDK entry points in the packaged Android manifest.
manifest=$("$tools/aapt" dump xmltree "$apk" AndroidManifest.xml)
client=$(printf '%s' "${YANDEX_CLIENT_ID:-}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
client=${client:-disabled}
grep -F -A1 '="com.yandex.auth.CLIENT_ID"' <<< "$manifest" | grep -F "=\"$client\"" >/dev/null
grep -F "=\"yx$client.oauth.yandex.ru\"" <<< "$manifest" >/dev/null
if [[ "$client" == disabled ]]; then
    echo "::warning::Yandex ID is disabled. Set the YANDEX_CLIENT_ID repository variable and rebuild."
fi
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    fingerprint=$(awk '/certificate SHA-256 digest:/ {print $NF; exit}' <<< "$signature")
    [[ "$fingerprint" =~ ^[[:xdigit:]]{64}$ ]]
    fingerprint=$(printf '%s' "$fingerprint" | tr '[:lower:]' '[:upper:]' | sed 's/../&:/g;s/:$//')
    {
        echo '### Яндекс ID · app.svoido.android'
        if [[ "$client" == disabled ]]; then
            echo 'Вход отключён. Задайте переменную репозитория `YANDEX_CLIENT_ID` и пересоберите APK.'
        else
            echo 'Client ID и адрес возврата проверены в APK. Вход требует проверки на устройстве.'
        fi
        echo
        echo "SHA-256 сертификата этого APK — \`$fingerprint\`"
    } >> "$GITHUB_STEP_SUMMARY"
fi

"$tools/zipalign" -c -P 16 4 "$apk"
badging=$("$tools/aapt" dump badging "$apk")
grep -F "package: name='app.svoido.android' versionCode='${version#*+}' versionName='${version%+*}'" <<< "$badging"
grep -F "launchable-activity: name='app.svoido.android.MainActivity'" <<< "$badging"
grep -E '^(sdkVersion|targetSdkVersion|native-code|application-debuggable)' <<< "$badging"
python3 - "$apk" <<'PY'
import sys
import zipfile
with zipfile.ZipFile(sys.argv[1]) as apk:
    if apk.testzip() is not None:
        raise SystemExit("Corrupt APK")
    for abi in ('arm64-v8a', 'armeabi-v7a', 'x86_64'):
        if apk.getinfo(f'lib/{abi}/libflutter.so').file_size == 0:
            raise SystemExit(f'Missing engine for {abi}')
    for name in apk.namelist():
        if name.lower().endswith(('.keystore', '.jks', '.sqlite', '.p12')):
            raise SystemExit('Unexpected private data in APK')
PY
sha256sum "$apk"
