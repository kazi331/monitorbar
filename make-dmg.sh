#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

rm -rf Build/dmg Build/MonitorBar.dmg
mkdir -p Build/dmg
cp -R Build/MonitorBar.app Build/dmg/

create-dmg \
  --volname "MonitorBar" \
  --volicon "AppIcon.icns" \
  --window-size 600 400 \
  --icon-size 120 \
  --icon "MonitorBar.app" 150 190 \
  --app-drop-link 450 190 \
  --hide-extension "MonitorBar.app" \
  Build/MonitorBar.dmg \
  Build/dmg/
