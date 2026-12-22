import Foundation

/// Edits the file where macOS 14 and later keep the chosen screen saver. Apple offers no API for
/// this, so the edit is limited to the "Idle" (screen saver) entries and leaves the rest as it was.
public enum ScreenSaverSettings {
    static let provider = "com.apple.wallpaper.choice.screen-saver"

    public static func choice(module: URL) throws -> [String: Any] {
        let configuration = ["module": ["relative": module.absoluteString]]
        return [
            "Provider": provider,
            "Files": [Any](),
            "Configuration": try PropertyListSerialization.data(
                fromPropertyList: configuration, format: .binary, options: 0),
        ]
    }

    /// The screen saver module the settings point to now.
    public static func currentModule(in settings: [String: Any]) -> URL? {
        for key in ["AllSpacesAndDisplays", "SystemDefault"] {
            guard let entry = settings[key] as? [String: Any],
                  let choice = choices(entry["Idle"])?.first,
                  let data = choice["Configuration"] as? Data,
                  let configuration = try? PropertyListSerialization.propertyList(from: data, format: nil)
                    as? [String: Any],
                  let module = configuration["module"] as? [String: Any],
                  let path = module["relative"] as? String
            else { continue }
            return URL(string: path)
        }
        return nil
    }

    public static func setting(_ choice: [String: Any], in settings: [String: Any], now: Date = Date()) -> [String: Any] {
        settings.mapValues { value in
            guard let entry = value as? [String: Any] else { return value }
            // An entry holds Desktop/Idle/Linked itself, or is a group (Spaces, Displays) of such entries.
            if entry["Type"] is String { return replacingIdle(in: entry, with: choice, now: now) }
            return setting(choice, in: entry, now: now)
        }
    }

    private static func replacingIdle(in entry: [String: Any], with choice: [String: Any], now: Date) -> [String: Any] {
        var entry = entry
        // "Linked" means one moving wallpaper serves as both; split it so only the screen saver changes.
        if let linked = entry.removeValue(forKey: "Linked") {
            entry["Desktop"] = entry["Desktop"] ?? linked
            entry["Type"] = "individual"
        } else if entry["Idle"] == nil {
            return entry
        }
        entry["Idle"] = [
            "Content": ["Choices": [choice], "Shuffle": "$null"] as [String: Any],
            "LastSet": now, "LastUse": now,
        ]
        return entry
    }

    private static func choices(_ section: Any?) -> [[String: Any]]? {
        ((section as? [String: Any])?["Content"] as? [String: Any])?["Choices"] as? [[String: Any]]
    }
}
