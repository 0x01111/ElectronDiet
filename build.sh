#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=12.0
app=build/ElectronDiet.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swift scripts/icon.swift
iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"
swiftc -O -import-objc-header Sources/Bridge.h Sources/*.swift -o "$app/Contents/MacOS/ElectronDiet"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
<key>CFBundleExecutable</key><string>ElectronDiet</string>
<key>CFBundleIdentifier</key><string>io.github.0x01111.ElectronDiet</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>3</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>LSMinimumSystemVersion</key><string>12.0</string>
</dict></plist>
PLIST
codesign --force --sign - "$app"
