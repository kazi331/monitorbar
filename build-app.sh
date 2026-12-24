#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release
BIN="$(swift build -c release --show-bin-path)"
APP="$PWD/Build/MonitorBar.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/MonitorBar" "$APP/Contents/MacOS/MonitorBar"
cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MonitorBar</string>
<key>CFBundleIdentifier</key><string>local.monitorbar</string>
<key>CFBundleName</key><string>MonitorBar</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
EOF
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
if [[ -n "${M1DDC_PATH:-}" ]]; then
  cp "$M1DDC_PATH" "$APP/Contents/Resources/m1ddc"
  chmod +x "$APP/Contents/Resources/m1ddc"
fi
codesign --force --deep --sign - "$APP"
# Liquid Glass needs "sdk" below to be 26.0 or newer.
xcrun vtool -show-build "$APP/Contents/MacOS/MonitorBar"
echo "Built: $APP"
