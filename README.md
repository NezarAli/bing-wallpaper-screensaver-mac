# Daybreak: Bing wallpaper and screen saver for Mac

A small Mac menu bar app that puts Bing's picture of the day on your desktop and in your screen saver every morning at 7.

- **Changes at 7 AM.** If your Mac is asleep or off at 7, it changes as soon as you open it.
- **Keeps one picture.** The old one is deleted when the new one is set.
- **Includes a screen saver** that shows the same picture with its title and a slow zoom.
- **Covers all your displays.** Each Space changes when you switch to it. Pictures are 4K when Bing has them.

## Install

You need macOS 14 or later and Apple's Command Line Tools (`xcode-select --install`). You don't need Xcode.

```bash
git clone https://github.com/NezarAli/bing-wallpaper-screensaver-mac.git
cd bing-wallpaper-screensaver-mac
./install.sh
```

This builds the app on your Mac, puts it in Applications and opens it. Look for the sunrise icon in the menu bar.

The first time it opens, Daybreak sets your wallpaper, selects its screen saver and turns on "Open at login". You can turn the last two off in its panel.

To update, run `git pull && ./install.sh`.

## Good to know

- **The screen saver never starts?** macOS decides when it starts. Set the time in System Settings > Lock Screen. Daybreak tells you if it is set to "Never".
- **Bing edition.** Bing has a different picture for some countries, and each changes at midnight there. "Automatic" picks your country's if it is ready by 7 AM your time, and otherwise an English edition that is.
- **Another wallpaper.** While Daybreak is running, it puts its picture back when you switch Spaces. Quit it to use a different wallpaper.
- **Privacy.** Daybreak only contacts bing.com, to get the picture. It collects nothing.

## Uninstall

1. In the panel, turn off "Use as screen saver" and "Open at login", then click Quit.
2. Run:

```bash
rm -r /Applications/Daybreak.app ~/Library/"Application Support"/Daybreak ~/Library/"Screen Savers"/Daybreak.saver
```

## For developers

| Folder | What it holds |
|---|---|
| `Sources/DaybreakCore` | When to change, Bing's replies, stored files, screen saver settings |
| `Sources/Daybreak` | The menu bar app |
| `Saver` | The screen saver |
| `Sources/Checks` | Self-checks: `swift run Checks` |

`./build.sh` builds `build/Daybreak.app` without installing it.

Apple has no public way to select a screen saver, so Daybreak edits the settings file macOS keeps for it (`~/Library/Application Support/com.apple.wallpaper/Store/Index.plist`). A future macOS version could change that file. If selecting it stops working, choose Daybreak in System Settings yourself; the daily picture will still update.

## Credits

The pictures belong to their photographers and agencies, and Bing allows their use only as wallpaper. This project is not connected with Microsoft or Bing. No pictures are included in this repository.

The code is under the [MIT License](LICENSE).
