import DaybreakCore
import ServiceManagement
import SwiftUI

@main
struct DaybreakApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Daybreak", systemImage: "sun.horizon.fill") {
            PanelView(updater: delegate.updater, screenSaver: delegate.screenSaver)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let updater = Updater()
    let screenSaver = ScreenSaver()
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !isOnReadOnlyVolume else { return askToMove() }
        updater.start()
        if UserDefaults.standard.bool(forKey: "hasLaunched") {
            screenSaver.updateInstalledCopy()
        } else {
            UserDefaults.standard.set(true, forKey: "hasLaunched")
            try? SMAppService.mainApp.register()
            screenSaver.set(true)
            showWindow()
        }
        screenSaver.refresh()
    }

    /// True when opened from the disk image, or from Downloads, where macOS runs a read-only copy.
    /// "Open at login" would then point to a place that disappears.
    private var isOnReadOnlyVolume: Bool {
        (try? Bundle.main.bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly ?? false
    }

    private func askToMove() {
        let alert = NSAlert()
        alert.messageText = "Move Daybreak to Applications first"
        alert.informativeText = "Drag Daybreak into your Applications folder, then open it from there."
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
        NSApp.terminate(nil)
    }

    /// Opening the app again shows the panel as a window. A full menu bar can hide the icon behind
    /// the notch, and this is then the only way to reach it.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindow()
        return false
    }

    private func showWindow() {
        let window = window ?? NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: true)
        window.title = "Daybreak"
        window.isReleasedWhenClosed = false
        if !window.isVisible {
            window.contentViewController = NSHostingController(
                rootView: PanelView(updater: updater, screenSaver: screenSaver))
            window.center()
        }
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}
