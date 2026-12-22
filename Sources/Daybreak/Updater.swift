import AppKit
import DaybreakCore
import Network

/// Keeps the desktop on today's picture: checks every minute, on wake, and when the network returns.
@MainActor
final class Updater: ObservableObject {
    @Published private(set) var picture: DailyPicture?
    @Published private(set) var isUpdating = false
    @Published private(set) var message: String?
    @Published var regionID: String {
        didSet {
            UserDefaults.standard.set(regionID, forKey: "region")
            Task { await update() }
        }
    }

    /// The time the user chose, or nil to follow Bing.
    @Published private var chosenMinute: Int? {
        didSet { UserDefaults.standard.set(chosenMinute, forKey: "changeMinute") }
    }

    static let automatic = "automatic"
    private let library = Library.standard
    private let network = NWPathMonitor()
    private var timer: Timer?
    private var notBefore = Date.distantPast
    private var activity: NSObjectProtocol?

    var region: Region {
        Region.named(regionID) ?? .automatic(country: Locale.current.region?.identifier)
    }

    var followsBing: Bool { chosenMinute == nil }

    var schedule: Schedule {
        get { chosenMinute.map(Schedule.init) ?? region.defaultSchedule() }
        set { chosenMinute = newValue == region.defaultSchedule() ? nil : newValue.minuteOfDay }
    }

    var imageURL: URL? { picture.map(library.file) }

    init() {
        regionID = UserDefaults.standard.string(forKey: "region") ?? Self.automatic
        chosenMinute = UserDefaults.standard.object(forKey: "changeMinute") as? Int
        picture = library.load()
    }

    func start() {
        // Without this, macOS may pause a menu bar app's timer. It does not keep the Mac awake.
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Change the wallpaper on time")

        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateIfDue() }
        }
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.retryNow() }
        }
        // macOS sets the wallpaper for the visible Space only, so each Space gets it when first shown.
        workspace.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reapply() }
        }
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.reapply() }
        }
        network.pathUpdateHandler = { [weak self] path in
            guard path.status == .satisfied else { return }
            Task { @MainActor in self?.retryNow() }
        }
        network.start(queue: .main)

        reapply()
        updateIfDue()
    }

    private func retryNow() {
        notBefore = .distantPast
        updateIfDue()
    }

    private func updateIfDue() {
        let now = Date()
        let isOtherRegion = picture?.region != region.id
        guard now >= notBefore, isOtherRegion || schedule.isDue(lastUpdated: picture?.updated, now: now) else { return }
        Task { await update() }
    }

    func update() async {
        guard !isUpdating else { return }
        isUpdating = true
        await fetch(region)
        isUpdating = false
        // The edition may have been changed while that was loading.
        updateIfDue()
    }

    private func fetch(_ region: Region) async {
        do {
            let entry = try await Bing.today(region: region)
            if var same = picture, same.id == entry.id {
                // Counts as today's change. Retrying until Bing has a new one would drift from the chosen time.
                same.updated = Date()
                same.region = region.id
                try library.save(same)
                picture = same
                reapply()
                message = "This is Bing's newest picture."
                return
            }
            let file = try library.add(try await Bing.download(entry))
            do {
                try show(file)
            } catch {
                try? FileManager.default.removeItem(at: file)
                throw error
            }
            let new = DailyPicture(entry: entry, region: region, fileName: file.lastPathComponent, updated: Date())
            try library.save(new)
            picture = new
            library.removeAll(except: new.fileName)
            message = nil
        } catch {
            notBefore = Date().addingTimeInterval(2 * 60)
            message = "Couldn't get a new picture. Trying again soon. (\(error.localizedDescription))"
        }
    }

    private func show(_ file: URL) throws {
        for screen in NSScreen.screens where NSWorkspace.shared.desktopImageURL(for: screen) != file {
            try NSWorkspace.shared.setDesktopImageURL(file, for: screen, options: [
                .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
                .allowClipping: true,
            ])
        }
    }

    private func reapply() {
        guard let imageURL else { return }
        try? show(imageURL)
    }
}
