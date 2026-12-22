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
let seven = Schedule(minuteOfDay: 7 * 60)
func due(_ last: String?, _ now: String, _ schedule: Schedule = seven) -> Bool {
    schedule.isDue(lastUpdated: last.map(date), now: date(now), calendar: amman)
}
check("first launch is due", due(nil, "2026-12-22T20:00:00Z"))
check("not due at 6:59", !due("2026-12-22T04:00:05Z", "2026-12-23T03:59:00Z"))
check("due at 7:00", due("2026-12-22T04:00:05Z", "2026-12-23T04:00:00Z"))
check("due when opened at 9:30", due("2026-12-22T04:00:05Z", "2026-12-23T06:30:00Z"))
check("due after a week asleep, even before 7", due("2026-12-15T04:00:05Z", "2026-12-23T02:00:00Z"))
check("not due twice in a day", !due("2026-12-23T06:30:00Z", "2026-12-23T20:00:00Z"))
check("due at 7:00 after a manual update at 6:50", due("2026-12-23T03:50:00Z", "2026-12-23T04:00:00Z"))
check("next change is tomorrow at 7",
      seven.nextChange(after: date("2026-12-22T20:00:00Z"), calendar: amman) == date("2026-12-23T04:00:00Z"))
let evening = Schedule(minuteOfDay: 21 * 60 + 30) // 18:30 UTC
check("a chosen time: not due at 21:29", !due("2026-12-22T18:30:05Z", "2026-12-23T18:29:00Z", evening))
check("a chosen time: due at 21:30", due("2026-12-22T18:30:05Z", "2026-12-23T18:30:00Z", evening))
check("a chosen time: next change is today",
      evening.nextChange(after: date("2026-12-22T10:00:00Z"), calendar: amman) == date("2026-12-22T18:30:00Z"))
check("midnight works", due("2026-12-22T20:59:00Z", "2026-12-22T21:00:00Z", Schedule(minuteOfDay: 0)))
check("a damaged setting still gives a time of day", Schedule(minuteOfDay: -60) == Schedule(minuteOfDay: 23 * 60))
let newYork = calendar("America/New_York")
check("7 AM stays 7 AM across a clock change",
      seven.nextChange(after: date("2026-03-07T13:00:00Z"), calendar: newYork) == date("2026-03-08T11:00:00Z"))

// Region
let winter = date("2026-12-22T20:00:00Z"), summer = date("2026-07-22T20:00:00Z")
check("Automatic: Germany gets the German edition", Region.automatic(country: "DE").id == "de-DE")
check("Automatic: Jordan gets International", Region.automatic(country: "JO").id == "en-WW")
check("Automatic: no country gets International", Region.automatic(country: nil).id == "en-WW")
func followingBing(_ id: String, _ zone: String, _ now: Date) -> Int {
    Region.named(id)!.defaultSchedule(now: now, calendar: calendar(zone)).minuteOfDay
}
check("International changes at 11:15 in Amman", followingBing("en-WW", "Asia/Amman", winter) == 11 * 60 + 15)
check("and at 10:15 in summer, when California's clocks move", followingBing("en-WW", "Asia/Amman", summer) == 10 * 60 + 15)
check("the German edition changes at 0:15 in Berlin", followingBing("de-DE", "Europe/Berlin", winter) == 15)
check("the Indian edition changes at 21:45 in Amman", followingBing("en-IN", "Asia/Amman", winter) == 21 * 60 + 45)

// Bing's reply
let reply = #"{"images":[{"url":"/th?id=A_1920x1080.jpg","urlbase":"/th?id=A","title":"T","copyright":"C","copyrightlink":"https://www.bing.com/x"}]}"#
let entry = try Bing.parse(Data(reply.utf8))
check("asks for 4K first", entry.imageURLs.map(\.absoluteString)
      == ["https://www.bing.com/th?id=A_UHD.jpg", "https://www.bing.com/th?id=A_1920x1080.jpg"])
check("keeps a real title", entry.title == "T" && entry.credit == "C")
let info = try Bing.parse(Data(reply.replacingOccurrences(of: "\"T\"", with: "\"Info\"")
    .replacingOccurrences(of: "\"C\"", with: "\"Campeche Beach, Brazil (© A B/Getty Images)\"").utf8))
check("titles an untitled picture by its place", info.title == "Campeche Beach, Brazil" && info.credit == "© A B/Getty Images")
check("rejects a picture from another site",
      (try? Bing.parse(Data(reply.replacingOccurrences(of: "/th?id=A\"", with: "//evil.example/A\"").utf8))) == nil)
check("rejects an unexpected reply", (try? Bing.parse(Data("<html>".utf8))) == nil)

// Library
let folder = FileManager.default.temporaryDirectory.appending(path: "daybreak-checks-\(UUID().uuidString)")
let library = Library(folder: folder)
let old = try library.add(Data("old".utf8)), new = try library.add(Data("new".utf8))
let other = folder.appending(path: "holiday.jpg")
try Data("mine".utf8).write(to: other)
let picture = DailyPicture(entry: entry, region: .automatic(country: "GB"), fileName: new.lastPathComponent, updated: winter)
try library.save(picture)
library.removeAll(except: picture.fileName)
let exists = { (url: URL) in FileManager.default.fileExists(atPath: url.path) }
check("deletes the old picture", !exists(old))
check("keeps the new picture", exists(new))
check("leaves other files alone", exists(other))
check("remembers the current picture", library.load() == picture && picture.region == "en-GB")
let record = folder.appending(path: "current.json")
var saved = try JSONSerialization.jsonObject(with: Data(contentsOf: record)) as! [String: Any]
saved["region"] = nil
try JSONSerialization.data(withJSONObject: saved).write(to: record)
check("reads a picture saved by version 1.0", library.load()?.fileName == picture.fileName)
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

// Bing itself (skipped with --offline)
if !CommandLine.arguments.contains("--offline") {
    let uk = try await Bing.today(region: Region.named("en-GB")!)
    let world = try await Bing.today(region: Region.named("en-WW")!)
    check("International after the UK gives the international picture", uk.id.contains("_EN-GB") && world.id.contains("_ROW"))
}

print(failures == 0 ? "\nAll checks passed." : "\n\(failures) failed.")
exit(failures == 0 ? 0 : 1)
