#!/usr/bin/env bash
# Builds Meridian.app into ./build. Pass --run to (re)launch it afterwards.
set -euo pipefail
cd "$(dirname "$0")/.."

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
CONFIG="${CONFIG:-release}"
APP="build/Meridian.app"

swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Meridian" "$APP/Contents/MacOS/Meridian"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# Compile the Icon Composer icon into Assets.car (+ a Meridian.icns fallback).
xcrun actool Resources/Meridian.icon \
    --compile "$APP/Contents/Resources" \
    --platform macosx --target-device mac --minimum-deployment-target 27.0 \
    --app-icon Meridian \
    --output-partial-info-plist "build/icon-partial.plist" \
    --errors --warnings --output-format human-readable-text >/dev/null
codesign --force --sign - "$APP" >/dev/null
echo "Built $APP"

if [[ "${1:-}" == "--run" ]]; then
    pkill -x Meridian 2>/dev/null || true
    open "$APP"
fi
