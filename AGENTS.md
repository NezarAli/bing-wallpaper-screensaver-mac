# Daybreak: guide for agents and contributors

Read this before changing anything. `README.md` is for the people who install the app.

## What it is

A Mac menu bar app (macOS 14 or later, Swift, SwiftUI) that sets Bing's picture of the day as the wallpaper and shows it in its own screen saver. It changes the picture once a day, catches up when the Mac was asleep or off, and keeps only the current picture. "Daybreak" is the app; the repository name is descriptive so people can find it by searching.

## Product decisions

Keep these unless the owner asks for a change.

- **Simple first.** One small window. Prefer a good default over a new setting.
- **One picture on disk.** The old one is deleted after the new one is set, never before.
- **Edition:** Automatic by default. It uses the country set on the Mac, or International (`en-WW`) if Bing has no edition for it.
- **Change time:** 15 minutes after that edition's midnight by default, or a time the user chooses.
- **Always reachable.** A full menu bar hides the icon behind the notch, so opening the app again must show its window.
- **No Microsoft branding.** "Bing" is a trademark: describe what the app works with, and don't name the app after it.
- **No Bing pictures in this repository**, including in screenshots. They are copyrighted.

## Commands

Only Apple's Command Line Tools are needed. Don't add anything that requires Xcode.

| Command | What it does |
|---|---|
| `swift run --scratch-path .build/checks Checks` | Runs the self-checks. Add `--offline` to skip the one that asks Bing. |
| `./build.sh` | Builds `build/Daybreak.app` for this Mac |
| `./install.sh` | Builds, replaces `/Applications/Daybreak.app` and opens it |
| `./make-dmg.sh` | Makes `build/Daybreak-<version>.dmg` for Apple silicon and Intel |
| `swift tools/make-icon.swift` | Redraws `Resources/Daybreak.icns` |

## Where things are

| Path | Contents |
|---|---|
| `Sources/DaybreakCore/Schedule.swift` | Whether a change is due, as pure date logic |
| `Sources/DaybreakCore/Region.swift` | Bing's editions, Automatic, and each edition's default time |
| `Sources/DaybreakCore/Bing.swift` | Asks Bing and downloads the picture |
| `Sources/DaybreakCore/Library.swift` | The picture folder and `current.json` |
| `Sources/DaybreakCore/ScreenSaverSettings.swift` | Edits macOS's screen saver setting, as a pure function |
| `Sources/Daybreak/Updater.swift` | The heart of the app: when to update, and setting the wallpaper |
| `Sources/Daybreak/ScreenSaver.swift` | Installs and selects the screen saver |
| `Sources/Daybreak/DaybreakApp.swift` | Launch, first run, menu bar icon and window |
| `Sources/Daybreak/PanelView.swift` | The one view, used in both the menu bar panel and the window |
| `Saver/DaybreakView.swift` | The screen saver, built separately by `build.sh` |
| `Sources/Checks/main.swift` | The self-checks |

Put logic that can be checked without a screen in `DaybreakCore`, and add a check for it.

## How a change happens

1. `Updater.updateIfDue()` runs every minute, on wake, and when the network returns.
2. An update is due if the last one was before the latest change time, or if the picture is from another edition. Comparing dates, rather than waiting for a timer at the change time, is what makes catching up work.
3. The new picture is saved, set as the wallpaper and recorded in `current.json`. Then the old file is deleted.
4. The screen saver reads `current.json` each time it starts, so it needs no daily change.

If Bing has nothing new when a change is due, that counts as the day's change. If a request fails, the app tries again after 2 minutes.

Data on the Mac:

- Picture and `current.json`: `~/Library/Application Support/Daybreak/`
- Preferences: `defaults read io.github.daybreak-wallpaper.Daybreak` (`region`, `changeMinute`, `hasLaunched`, `previousScreenSaver`)
- Installed screen saver: `~/Library/Screen Savers/Daybreak.saver`

## Traps

Each of these has a reason. Don't "simplify" them away.

- **Bing requests must not keep cookies.** Bing stores the last edition in a cookie, and it overrides `en-WW`. With cookies, switching from the UK to International keeps returning the UK picture.
- **Each picture needs a new file name.** macOS ignores a changed wallpaper file that has the same name.
- **macOS sets the wallpaper for the visible Space only.** The app sets it again when the Space or the displays change.
- **There is no public API for choosing a screen saver.** The app edits `~/Library/Application Support/com.apple.wallpaper/Store/Index.plist` and restarts `WallpaperAgent`. Change only the `Idle` entries, and keep a way back to the earlier choice.
- **International pictures are all titled "Info".** `Bing.parse` uses the description as the title instead.
- **The screen saver runs in a sandbox.** `NSHomeDirectory()` is a container there, so it finds the real home folder with `getpwuid`.
- **Files copied from a downloaded app keep its quarantine mark**, which can stop the screen saver from loading. `ScreenSaver.install()` removes it from that copy only.
- **The app must not run from the disk image.** "Open at login" would point to a place that disappears, so it asks to be moved first.
- **Don't change the bundle identifier.** People would lose their settings and "Open at login".
- **`Picture` is already a macOS type**, so the model is called `DailyPicture`.
- **Command Line Tools have no XCTest or Swift Testing**, so the checks are a plain program. They also can't build for two processors at once, so `build.sh` builds each and joins them with `lipo`.
- **Keep `-fs HFS+` in `make-dmg.sh`.** Without it, the new image could stay attached and refuse to open.

## Testing on a real Mac

`./install.sh` changes the wallpaper and screen saver of the Mac it runs on. Ask its owner first.

To see a daily change without waiting, quit the app, edit `current.json` so that `id` is any other text and `updated` (seconds since 2001) is two days earlier, and open the app. Within seconds there should be a new picture, and only one `bing-*.jpg`.

When taking a screenshot, capture only the app's window (`screencapture -l <window id>`), never an area of the screen: other windows may be private.

Not tested yet: waking from a real overnight sleep, several Spaces or displays, the screen saver running full screen, and Intel Macs.

## Versions and releases

- The version is `CFBundleShortVersionString` in `Resources/Info.plist`, and nowhere else. `build.sh` copies it to the screen saver.
- Use three numbers. Raise the last for fixes (1.0.1), the middle for new features (1.1.0), and the first for big changes (2.0.0).
- **Change the version only when publishing a release, and publish only when the owner asks.** Work and local builds in between keep the current number.
- To publish: run the checks, raise the version and `CFBundleVersion`, run `./make-dmg.sh`, test the disk image, commit, push, then create a GitHub release tagged `v<version>` with the `.dmg` attached.
- The app is signed ad hoc, not notarized, so macOS blocks the first opening of a download. Keep the "Open Anyway" steps in the README and the release notes.

## Before you commit

- Run the checks, and build with no warnings.
- Update `README.md` if people will notice the change, and this file if it changes a decision, a trap or a command.
- This repository is public. Leave out personal details, names of real folders and work email addresses, and commit with a GitHub `noreply` address.
