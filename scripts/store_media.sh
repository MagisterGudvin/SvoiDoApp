#!/usr/bin/env bash
set -euo pipefail
out=${1:?output directory}
mkdir -p "$out"/{icon,screenshots,metadata}
assets=$(mktemp -d)
trap 'rm -rf "$assets"' EXIT
for file in logo.svg widget-light.png modern-mountains-dark.png modern-disk-light.png; do
  git show "77a91f3946a0454920b3bd3673181ca3d9c90ee9:$file" > "$assets/$file"
done
# Extend the official launcher gradient to the edges for the store.
sed 's/rx="23"/rx="0"/' "$assets/logo.svg" > "$assets/icon.svg"
rsvg-convert -w 512 -h 512 -b '#1463f3' "$assets/icon.svg" > "$out/icon/icon-512.png"
shot() {
  convert "$1" -background '#ecf2ff' -gravity center -resize 1080x1920 -extent 1080x1920 -alpha remove -strip "$out/screenshots/$2.png"
  test "$(stat -c %s "$out/screenshots/$2.png")" -lt 3000000
}
shot docs/previews/modern-day-light.png 01-my-day
shot docs/previews/modern-create-light.png 02-create-task
shot docs/previews/modern-lists-dark.png 03-lists
shot docs/previews/modern-edit-light.png 04-reminders
shot docs/previews/modern-plan-light.png 05-planning
shot "$assets/widget-light.png" 06-widget
shot "$assets/modern-mountains-dark.png" 07-appearance
shot "$assets/modern-disk-light.png" 08-sync
python3 - "$out" <<'PY'
import json, pathlib, sys
strings=json.loads(pathlib.Path('lib/l10n/app_ru.arb').read_text())
pathlib.Path(sys.argv[1], 'metadata/privacy.md').write_text('\n\n'.join(
    '## '+strings[f'privacyHeading{i}']+'\n\n'+strings[f'privacyBody{i}'] for i in range(6)))
PY
