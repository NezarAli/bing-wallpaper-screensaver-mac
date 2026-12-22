# Daybreak: Bing wallpaper and screen saver for Mac

A small Mac menu bar app that puts Bing's picture of the day on your desktop and in your screen saver.

- **Changes every day by itself**, 15 minutes after Bing has a new picture, or at a time you choose. If your Mac is asleep or off then, it changes as soon as you open it.
- **Keeps one picture.** The old one is deleted when the new one is set.
- **Includes a screen saver** that shows the same picture with its title and a slow zoom.
- **Covers all your displays.** Each Space changes when you switch to it. Pictures are 4K when Bing has them.

## Install

You need macOS 14 or later.

1. Download the `.dmg` file from the [latest release](https://github.com/NezarAli/bing-wallpaper-screensaver-mac/releases/latest).
2. Open it and drag Daybreak to Applications.
3. Open Daybreak from Applications. **macOS will block it the first time**, because the app isn't registered with Apple (that needs a paid developer account).
4. Within an hour, go to System Settings > Privacy & Security, scroll down and click **Open Anyway** next to Daybreak. [Apple's guide](https://support.apple.com/guide/mac-help/mh40616/mac) explains this step and when it is safe.

The first time it opens, Daybreak sets your wallpaper, selects its screen saver and turns on "Open at login". You can turn the last two off in its window. After that, look for the sunrise icon in the menu bar.

To update, quit Daybreak and replace it with the new version.

### Or build it yourself

This avoids the macOS warning. You need Apple's Command Line Tools (`xcode-select --install`), but not Xcode.

```bash
git clone https://github.com/NezarAli/bing-wallpaper-screensaver-mac.git
cd bing-wallpaper-screensaver-mac
./install.sh
```

To update, run `git pull && ./install.sh`.

## Good to know

- **Can't see the icon?** When the menu bar is full, macOS hides icons behind the notch. Open Daybreak again from Applications or Spotlight to show its window.
- **The screen saver never starts?** macOS decides when it starts. Set the time in System Settings > Lock Screen. Daybreak tells you if it is set to "Never".
- **The screen saver isn't selected?** Apple has no official way for apps to select one, so a macOS update could break this. Choose Daybreak in System Settings > Screen Saver yourself; its picture will still change every day.
- **Bing edition.** Bing has a different picture for some countries. "Automatic" uses the country set on your Mac (System Settings > General > Language & Region), or International if Bing has no edition for it.
- **Change time.** Each edition gets its new picture at midnight in its own country (International: midnight in California). If you choose an earlier time of day than that, you get the picture from the day before.
- **Another wallpaper.** While Daybreak is running, it puts its picture back when you switch Spaces. Quit it to use a different wallpaper.
- **Privacy.** Daybreak only contacts bing.com, to get the picture. It collects nothing.

## Uninstall

1. In Daybreak's window, turn off "Use as screen saver" and "Open at login", then click Quit.
2. Run:

```bash
rm -r /Applications/Daybreak.app ~/Library/"Application Support"/Daybreak ~/Library/"Screen Savers"/Daybreak.saver
```

## Working on the code

[AGENTS.md](AGENTS.md) explains how the app works, its commands and its traps. It is written for both people and AI agents.

## Credits

The pictures belong to their photographers and agencies, and Bing allows their use only as wallpaper. This project is not connected with Microsoft or Bing. No pictures are included in this repository.

The code is under the [MIT License](LICENSE).
