#!/bin/bash
# Builds Daybreak, puts it in Applications and opens it. Run again to update.
set -euo pipefail
cd "$(dirname "$0")"

./build.sh
osascript -e 'quit app id "io.github.daybreak-wallpaper.Daybreak"' >/dev/null 2>&1 || true
sleep 1
rm -rf /Applications/Daybreak.app
mv build/Daybreak.app /Applications/
open /Applications/Daybreak.app
echo "Daybreak is running. Look for the sunrise icon in the menu bar, or open Daybreak again to show its window."
