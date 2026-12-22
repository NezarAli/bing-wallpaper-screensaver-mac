#!/bin/bash
# Makes build/Daybreak-<version>.dmg, for Apple silicon and Intel Macs.
set -euo pipefail
cd "$(dirname "$0")"

ARCHS="arm64 x86_64" ./build.sh
dmg=build/Daybreak-$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist).dmg
folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
mv build/Daybreak.app "$folder/"
ln -s /Applications "$folder/Applications"
hdiutil create -quiet -volname Daybreak -srcfolder "$folder" -fs HFS+ -format UDZO -ov "$dmg"
echo "Made $dmg"
