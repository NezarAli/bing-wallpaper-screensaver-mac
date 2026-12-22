import AppKit
import DaybreakCore

/// Installs Daybreak's screen saver and selects it, or puts the earlier choice back.
@MainActor
final class ScreenSaver: ObservableObject {
    @Published private(set) var isOn = false
    @Published private(set) var neverStarts = false
    @Published private(set) var problem: String?

    private let files = FileManager.default
    private let home = FileManager.default.homeDirectoryForCurrentUser
    private var installed: URL { home.appending(path: "Library/Screen Savers/Daybreak.saver", directoryHint: .isDirectory) }
    private var settingsFile: URL { home.appending(path: "Library/Application Support/com.apple.wallpaper/Store/Index.plist") }
    private var previousKey: String { "previousScreenSaver" }

    func refresh() {
        isOn = (try? readSettings()).flatMap(ScreenSaverSettings.currentModule)?.lastPathComponent == "Daybreak.saver"
        // 0 means "Never"; no value means macOS's default, which does start.
        let idle = CFPreferencesCopyValue("idleTime" as CFString, "com.apple.screensaver" as CFString,
                                          kCFPreferencesCurrentUser, kCFPreferencesCurrentHost) as? Int
        neverStarts = idle == 0
    }

    func set(_ on: Bool) {
        do {
            if on { try turnOn() } else { try turnOff() }
            problem = nil
        } catch {
            problem = "Couldn't change the screen saver. You can choose it in System Settings."
        }
        refresh()
    }

    /// After an app update, replaces the installed screen saver with the new one.
    func updateInstalledCopy() {
        if files.fileExists(atPath: installed.path) { try? install() }
    }

    private func turnOn() throws {
        try install()
        let settings = try readSettings()
        if let module = ScreenSaverSettings.currentModule(in: settings), module.lastPathComponent != "Daybreak.saver" {
            UserDefaults.standard.set(module.absoluteString, forKey: previousKey)
        }
        try select(installed, in: settings)
    }

    private func turnOff() throws {
        let previous = UserDefaults.standard.string(forKey: previousKey).flatMap(URL.init(string:))
        let fallback = URL(filePath: "/System/Library/ExtensionKit/Extensions/Ventura.appex", directoryHint: .notDirectory)
        try select(previous ?? fallback, in: try readSettings())
    }

    private func install() throws {
        guard let bundled = Bundle.main.url(forResource: "Daybreak", withExtension: "saver") else {
            throw CocoaError(.fileNoSuchFile)
        }
        try files.createDirectory(at: installed.deletingLastPathComponent(), withIntermediateDirectories: true)
        if files.fileExists(atPath: installed.path) { try files.removeItem(at: installed) }
        try files.copyItem(at: bundled, to: installed)
        // The copy keeps the "downloaded" mark of an app that came from the internet. macOS could then
        // refuse to load the screen saver, although the person has already approved the app it is part of.
        let contents = files.enumerator(at: installed, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? []
        for file in [installed] + contents { removexattr(file.path, "com.apple.quarantine", XATTR_NOFOLLOW) }
    }

    private func readSettings() throws -> [String: Any] {
        let data = try Data(contentsOf: settingsFile)
        guard let settings = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            throw CocoaError(.propertyListReadCorrupt)
        }
        return settings
    }

    private func select(_ module: URL, in settings: [String: Any]) throws {
        let new = ScreenSaverSettings.setting(try ScreenSaverSettings.choice(module: module), in: settings)
        try PropertyListSerialization.data(fromPropertyList: new, format: .binary, options: 0)
            .write(to: settingsFile, options: .atomic)
        // The older setting, which some parts of macOS still read.
        let legacy: [String: Any] = [
            "moduleName": module.deletingPathExtension().lastPathComponent, "path": module.path, "type": 0,
        ]
        let domain = "com.apple.screensaver" as CFString
        CFPreferencesSetValue("moduleDict" as CFString, legacy as CFDictionary, domain,
                              kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        // macOS restarts this helper by itself, and it then reads the new settings.
        let restart = Process()
        restart.executableURL = URL(filePath: "/usr/bin/killall")
        restart.arguments = ["WallpaperAgent"]
        try restart.run()
        restart.waitUntilExit()
    }
}
