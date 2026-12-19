#!/bin/bash
# Build Oyster Button Helper and package it as a DMG for GitHub Releases.
#
# The app is ad-hoc signed and not notarized (that needs a paid Apple Developer
# account), so on first launch people have to allow it in System Settings >
# Privacy & Security > Open Anyway. The README and release notes explain this.
#
# Usage: scripts/make-dmg.sh            builds build/Oyster-Button-Helper-<version>.dmg
#        scripts/make-dmg.sh --publish  also creates GitHub release v<version>
# The version is CFBundleShortVersionString in helper/build.sh: raise it before
# each release.

set -euo pipefail
cd "$(dirname "$0")/.."

NAME="Oyster Button Helper"
APP="helper/build/$NAME.app"

if [ "${1:-}" = "--publish" ]; then
    # The release tag points at the commit on GitHub, so make sure that's what gets built.
    git fetch --quiet origin
    if [ -n "$(git status --porcelain)" ] || [ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]; then
        echo "Commit and push everything to main before publishing." >&2
        exit 1
    fi
fi

helper/build.sh --no-install

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
DMG="build/Oyster-Button-Helper-$VERSION.dmg"

STAGING=$(mktemp -d)
trap 'rm -rf "$STAGING"' EXIT
cp -R "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"
mkdir -p build
rm -f "$DMG"
hdiutil create -quiet -format UDZO -volname "$NAME $VERSION" -srcfolder "$STAGING" "$DMG"
echo "Created $DMG"

if [ "${1:-}" = "--publish" ]; then
    TAG="v$VERSION"
    if gh release view "$TAG" > /dev/null 2>&1; then
        echo "Release $TAG already exists. Raise the version in helper/build.sh first." >&2
        exit 1
    fi
    gh release create "$TAG" "$DMG" "firmware/code.py" --target "$(git rev-parse HEAD)" \
        --title "Oyster Button Box $VERSION" --notes "$(cat <<'NOTES'
## Downloads

- **Oyster-Button-Helper-*.dmg**: the Mac app (macOS 13 or later, Apple silicon and Intel)
- **code.py**: the program for the RP2040-Zero board

## Install

1. Copy **code.py** onto the board's `CIRCUITPY` drive.
2. Open the DMG and drag **Oyster Button Helper** into **Applications**, then open it.
3. macOS will say it can't verify the app, because it isn't notarized by Apple. Go to **System Settings › Privacy & Security**, scroll down, and click **Open Anyway**.
4. Allow it in **System Settings › Privacy & Security › Accessibility**.

Wiring, board setup and fixes are in the [README](https://github.com/wesvasher/OysterButtonBox#readme).
NOTES
)"
fi
