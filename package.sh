#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./test.sh
./build.sh
codesign --verify --deep --strict build/ElectronDiet.app
plutil -lint build/ElectronDiet.app/Contents/Info.plist
cd build
stage=$(mktemp -d ./stage.XXXXXX)
trap 'rm -rf "$stage"' EXIT
name="ElectronDiet-1.0.0-$(uname -m)"
ditto ElectronDiet.app "$stage/ElectronDiet.app"
ln -s /Applications "$stage/Applications"
hdiutil create -srcfolder "$stage" -format UDZO -volname ElectronDiet -ov "$name.dmg"
hdiutil verify "$name.dmg"
ditto -c -k --keepParent ElectronDiet.app "$name.zip"
unzip -tq "$name.zip"
LC_ALL=C shasum -a 256 "$name.dmg" "$name.zip" > "$name.sha256"
