#!/bin/bash
# Builds "Oyster Button Helper.app" and installs it in ~/Applications.
#   helper/build.sh
set -euo pipefail
cd "$(dirname "$0")"

NAME="Oyster Button Helper"
APP="build/$NAME.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS"

swiftc -O main.swift -o "$APP/Contents/MacOS/OysterButtonHelper"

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
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"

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
