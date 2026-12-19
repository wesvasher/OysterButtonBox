#!/bin/bash
# Builds "Oyster Button Helper.app" (Apple silicon + Intel) and installs it in
# ~/Applications.
#   helper/build.sh               build and install
#   helper/build.sh --no-install  only build helper/build/Oyster Button Helper.app
set -euo pipefail
cd "$(dirname "$0")"

NAME="Oyster Button Helper"
APP="build/$NAME.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS"

for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos13.0" main.swift -o "build/helper-$arch"
done
lipo -create build/helper-arm64 build/helper-x86_64 -output "$APP/Contents/MacOS/OysterButtonHelper"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Oyster Button Helper</string>
    <key>CFBundleIdentifier</key><string>local.oysterbuttonbox.helper</string>
    <key>CFBundleExecutable</key><string>OysterButtonHelper</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"

if [ "${1:-}" = "--no-install" ]; then
    echo "Built helper/$APP"
    exit 0
fi

mkdir -p ~/Applications
pkill -x OysterButtonHelper || true
rm -rf ~/Applications/"$NAME.app"
cp -R "$APP" ~/Applications/
echo "Installed ~/Applications/$NAME.app"

# If it starts at login (see README), register it again and start the new copy.
# Just restarting it isn't enough: macOS ties the login item to the old copy's
# signature and refuses to start a rebuilt one.
LABEL="local.oysterbuttonbox.helper"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
if [ -f "$PLIST" ]; then
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
    sleep 1
    launchctl bootstrap "gui/$(id -u)" "$PLIST"
    echo "Restarted the helper"
fi
