#!/bin/bash
# Builds build/Daybreak.app. Needs only Apple's Command Line Tools (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release --product Daybreak

app=build/Daybreak.app/Contents
saver=$app/Resources/Daybreak.saver/Contents
rm -rf build/Daybreak.app
mkdir -p "$app/MacOS" "$saver/MacOS"

cp "$(swift build -c release --show-bin-path)/Daybreak" "$app/MacOS/"
cp Resources/Info.plist "$app/"
cp Resources/Daybreak.icns "$app/Resources/"

swiftc -O -parse-as-library -module-name DaybreakSaver -target "$(uname -m)-apple-macos14.0" \
  -emit-library -Xlinker -bundle Saver/DaybreakView.swift -o "$saver/MacOS/Daybreak"
cp Resources/Saver-Info.plist "$saver/Info.plist"

codesign --force --sign - "$app/Resources/Daybreak.saver"
codesign --force --sign - build/Daybreak.app
echo "Built build/Daybreak.app"
