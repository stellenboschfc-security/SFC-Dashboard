#!/bin/bash
# Builds "SFC Security.app" and SFC-Security-mac.dmg. Runs on a Mac (GitHub Actions macos runner or any Mac with Xcode command line tools).
# (23 Dec 2026: app version 1.1)
set -euo pipefail
cd "$(dirname "$0")"
rm -rf build && mkdir -p build
APP="build/SFC Security.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -target arm64-apple-macos12.0  -o build/sfc-arm64  main.swift
swiftc -O -target x86_64-apple-macos12.0 -o build/sfc-x86_64 main.swift
lipo -create build/sfc-arm64 build/sfc-x86_64 -output "$APP/Contents/MacOS/SFC Security"
cp Info.plist "$APP/Contents/Info.plist"
# icon
mkdir -p build/AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s AppIcon.png --out build/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  d=$((s*2)); sips -z $d $d AppIcon.png --out build/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
# free "ad-hoc" signature (no paid Apple account); macOS asks once to allow it
codesign --force --deep -s - "$APP"
codesign --verify --verbose "$APP"
# disk image with a shortcut to Applications
mkdir -p build/dmg && cp -R "$APP" build/dmg/ && ln -s /Applications build/dmg/Applications
hdiutil create -volname "SFC Security" -srcfolder build/dmg -ov -format UDZO build/SFC-Security-mac.dmg
ls -la build
