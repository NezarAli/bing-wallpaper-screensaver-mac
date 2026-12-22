// Self-checks, run with: swift run Checks
// (A plain program because Apple's test frameworks need the full Xcode.)
import DaybreakCore
import Foundation

var failures = 0
func check(_ what: String, _ passed: Bool) {
    print(passed ? "ok    \(what)" : "FAIL  \(what)")
    if !passed { failures += 1 }
}

func calendar(_ zone: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone)!
    return calendar
}
func date(_ text: String) -> Date { try! Date(text, strategy: .iso8601) }

// Schedule, in Amman (UTC+3): 7 AM is 04:00 UTC.
let amman = calendar("Asia/Amman")
func due(_ last: String?, _ now: String) -> Bool {
    Schedule.isDue(lastUpdated: last.map(date), now: date(now), calendar: amman)
}
check("first launch is due", due(nil, "2026-12-22T20:00:00Z"))
check("not due at 6:59", !due("2026-12-22T04:00:05Z", "2026-12-23T03:59:00Z"))
check("due at 7:00", due("2026-12-22T04:00:05Z", "2026-12-23T04:00:00Z"))
check("due when opened at 9:30", due("2026-12-22T04:00:05Z", "2026-12-23T06:30:00Z"))
check("due after a week asleep, even before 7", due("2026-12-15T04:00:05Z", "2026-12-23T02:00:00Z"))
check("not due twice in a day", !due("2026-12-23T06:30:00Z", "2026-12-23T20:00:00Z"))
check("due at 7:00 after a manual update at 6:50", due("2026-12-23T03:50:00Z", "2026-12-23T04:00:00Z"))
check("next change is tomorrow at 7",
      Schedule.nextChange(after: date("2026-12-22T20:00:00Z"), calendar: amman) == date("2026-12-23T04:00:00Z"))
let newYork = calendar("America/New_York")
check("7 AM stays 7 AM across a clock change",
      Schedule.nextChange(after: date("2026-03-07T13:00:00Z"), calendar: newYork) == date("2026-03-08T11:00:00Z"))

// Region
let winter = date("2026-12-22T20:00:00Z")
func automatic(_ country: String?, _ zone: String) -> String {
    Region.automatic(country: country, now: winter, calendar: calendar(zone)).id
}
check("Jordan gets the UK edition", automatic("JO", "Asia/Amman") == "en-GB")
check("US in New York gets the US edition", automatic("US", "America/New_York") == "en-US")
check("a US Mac in Amman gets one that is ready by 7", automatic("US", "Asia/Amman") == "en-GB")
check("Germany gets the German edition", automatic("DE", "Europe/Berlin") == "de-DE")
check("no country still gets an edition", automatic(nil, "Europe/London") == "en-GB")

// Bing's reply
let reply = #"{"images":[{"url":"/th?id=A_1920x1080.jpg","urlbase":"/th?id=A","title":"T","copyright":"C","copyrightlink":"https://www.bing.com/x"}]}"#
let entry = try Bing.parse(Data(reply.utf8))
check("asks for 4K first", entry.imageURLs.map(\.absoluteString)
      == ["https://www.bing.com/th?id=A_UHD.jpg", "https://www.bing.com/th?id=A_1920x1080.jpg"])
check("rejects a picture from another site",
      (try? Bing.parse(Data(reply.replacingOccurrences(of: "/th?id=A\"", with: "//evil.example/A\"").utf8))) == nil)
check("rejects an unexpected reply", (try? Bing.parse(Data("<html>".utf8))) == nil)

// Library
let folder = FileManager.default.temporaryDirectory.appending(path: "daybreak-checks-\(UUID().uuidString)")
let library = Library(folder: folder)
let old = try library.add(Data("old".utf8)), new = try library.add(Data("new".utf8))
let other = folder.appending(path: "holiday.jpg")
try Data("mine".utf8).write(to: other)
let picture = DailyPicture(entry: entry, fileName: new.lastPathComponent, updated: winter)
try library.save(picture)
library.removeAll(except: picture.fileName)
let exists = { (url: URL) in FileManager.default.fileExists(atPath: url.path) }
check("deletes the old picture", !exists(old))
check("keeps the new picture", exists(new))
check("leaves other files alone", exists(other))
check("remembers the current picture", library.load() == picture)
try FileManager.default.removeItem(at: new)
check("starts over if the picture is gone", library.load() == nil)
try FileManager.default.removeItem(at: folder)

// Screen saver settings
let apple = URL(string: "file:///System/Library/ExtensionKit/Extensions/Ventura.appex")!
let ours = URL(string: "file:///Users/someone/Library/Screen%20Savers/Daybreak.saver/")!
let desktop: [String: Any] = ["Content": ["Choices": [["Provider": "image"]]]]
let idle: [String: Any] = ["Content": ["Choices": [try ScreenSaverSettings.choice(module: apple)]]]
let before: [String: Any] = [
    "AllSpacesAndDisplays": ["Type": "idle", "Idle": idle],
    "SystemDefault": ["Type": "individual", "Desktop": desktop, "Idle": idle],
    "Displays": ["D": ["Type": "linked", "Linked": desktop]],
    "Spaces": ["S": ["Default": ["Type": "individual", "Desktop": desktop, "Idle": idle],
                     "Displays": ["D": ["Type": "desktop", "Desktop": desktop]]]],
]
let after = ScreenSaverSettings.setting(try ScreenSaverSettings.choice(module: ours), in: before)
func at(_ path: String) -> Any? {
    path.split(separator: "/").reduce(after as Any?) { ($0 as? [String: Any])?[String($1)] }
}
func same(_ a: Any?, _ b: Any) -> Bool { (a as? NSObject) == (b as? NSObject) }
check("reads the current screen saver", ScreenSaverSettings.currentModule(in: before) == apple)
check("selects ours", ScreenSaverSettings.currentModule(in: after) == ours)
check("changes every Space", at("Spaces/S/Default/Idle/LastSet") != nil)
check("keeps the wallpaper", same(at("SystemDefault/Desktop"), desktop) && same(at("Spaces/S/Default/Desktop"), desktop))
check("splits a linked wallpaper", same(at("Displays/D/Desktop"), desktop) && at("Displays/D/Idle") != nil && at("Displays/D/Linked") == nil)
check("adds nothing to a wallpaper-only entry", at("Spaces/S/Displays/D/Idle") == nil)

print(failures == 0 ? "\nAll checks passed." : "\n\(failures) failed.")
exit(failures == 0 ? 0 : 1)
