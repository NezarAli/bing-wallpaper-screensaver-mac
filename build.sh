#!/bin/bash
# Builds build/Daybreak.app for this Mac. Needs only Apple's Command Line Tools (xcode-select --install).
# For Apple silicon and Intel together: ARCHS="arm64 x86_64" ./build.sh
set -euo pipefail
cd "$(dirname "$0")"

app=build/Daybreak.app/Contents
saver=$app/Resources/Daybreak.saver/Contents
apps=() savers=()

for arch in ${ARCHS:-$(uname -m)}; do
  options=(-c release --product Daybreak --triple "$arch-apple-macosx14.0" --scratch-path ".build/$arch")
  swift build "${options[@]}"
  apps+=("$(swift build "${options[@]}" --show-bin-path)/Daybreak")
  swiftc -O -parse-as-library -module-name DaybreakSaver -target "$arch-apple-macos14.0" \
    -emit-library -Xlinker -bundle Saver/DaybreakView.swift -o ".build/$arch/DaybreakSaver"
  savers+=(".build/$arch/DaybreakSaver")
done

rm -rf build/Daybreak.app
mkdir -p "$app/MacOS" "$saver/MacOS"
lipo -create "${apps[@]}" -output "$app/MacOS/Daybreak"
lipo -create "${savers[@]}" -output "$saver/MacOS/Daybreak"
cp Resources/Info.plist "$app/"
cp Resources/Daybreak.icns "$app/Resources/"
cp Resources/Saver-Info.plist "$saver/Info.plist"
for key in CFBundleShortVersionString CFBundleVersion; do
  plutil -insert "$key" -string "$(plutil -extract "$key" raw Resources/Info.plist)" "$saver/Info.plist"
done

codesign --force --sign - "$app/Resources/Daybreak.saver"
codesign --force --sign - build/Daybreak.app
echo "Built build/Daybreak.app"
