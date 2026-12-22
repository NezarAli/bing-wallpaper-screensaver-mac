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

    func applicationDidFinishLaunching(_ notification: Notification) {
        updater.start()
        if UserDefaults.standard.bool(forKey: "hasLaunched") {
            screenSaver.updateInstalledCopy()
        } else {
            UserDefaults.standard.set(true, forKey: "hasLaunched")
            try? SMAppService.mainApp.register()
            screenSaver.set(true)
        }
        screenSaver.refresh()
    }
}
