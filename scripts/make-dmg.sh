#!/bin/bash
# Build Snatch.app and package it into a distributable DMG.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist 2>/dev/null || echo 0.1)}"

echo "▶ building app"
./build-app.sh release

STAGE="$(mktemp -d)/Snatch"
mkdir -p "$STAGE"
cp -R Snatch.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"

mkdir -p dist
DMG="dist/Snatch-${VERSION}.dmg"
rm -f "$DMG"

echo "▶ creating $DMG"
hdiutil create -volname "Snatch" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

echo "✓ $DMG"
shasum -a 256 "$DMG"
echo "  (put this sha256 into Casks/snatch.rb before publishing)"
