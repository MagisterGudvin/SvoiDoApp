#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
git diff --exit-code -- lib/core/storage/database.g.dart 'lib/l10n/strings*.dart'
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub
python3 scripts/check_dependencies.py
flutter build apk --debug --no-pub
scripts/verify_apk.sh
