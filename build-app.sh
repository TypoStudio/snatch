#!/bin/bash
# Build Snatch and assemble Snatch.app (menu-bar agent app).
set -euo pipefail
cd "$(dirname "$0")"

CONFIG="${1:-release}"
APP="Snatch.app"

echo "▸ swift build ($CONFIG)"
swift build -c "$CONFIG"

BIN=".build/$CONFIG/Snatch"

echo "▸ assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Snatch"
cp Info.plist "$APP/Contents/Info.plist"

# SPM resource bundle (github / buy-me-a-coffee images).
if [ -d ".build/$CONFIG/Snatch_Snatch.bundle" ]; then
  cp -R ".build/$CONFIG/Snatch_Snatch.bundle" "$APP/Contents/Resources/"
fi

# App icon (.icns) from the 1024 master.
if [ -f assets/icon-1024.png ]; then
  echo "▸ generating AppIcon.icns"
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for s in 16 32 128 256 512; do
    sips -z "$s" "$s"        assets/icon-1024.png --out "$ICONSET/icon_${s}x${s}.png"    >/dev/null
    sips -z "$((s*2))" "$((s*2))" assets/icon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
fi

# Ad-hoc sign so the accessibility grant sticks for this build.
codesign --force --sign - "$APP"

echo "✓ built $(pwd)/$APP"
