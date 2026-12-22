import DaybreakCore
import ServiceManagement
import SwiftUI

struct PanelView: View {
    @ObservedObject var updater: Updater
    @ObservedObject var screenSaver: ScreenSaver
    @State private var opensAtLogin = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            picture
            VStack(alignment: .leading, spacing: 3) {
                Text(updater.picture?.title ?? "Getting today's picture…").font(.headline)
                if let credit = updater.picture?.credit {
                    Text(credit).font(.caption).foregroundStyle(.secondary)
                }
                Text(updater.message ?? schedule).font(.caption).foregroundStyle(.secondary).padding(.top, 2)
            }
            .fixedSize(horizontal: false, vertical: true)

            Divider()

            row("Use as screen saver", isOn: Binding(get: { screenSaver.isOn }, set: screenSaver.set))
            if let problem = screenSaver.problem {
                Text(problem).font(.caption).foregroundStyle(.red)
            } else if screenSaver.isOn && screenSaver.neverStarts {
                HStack {
                    Text("Your Mac is set to never start it.").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Change…") { open("x-apple.systempreferences:com.apple.Lock-Screen-Settings.extension") }
                        .controlSize(.small)
                }
            }
            row("Open at login", isOn: Binding(get: { opensAtLogin }, set: setOpensAtLogin))
            Picker("Bing edition", selection: $updater.regionID) {
                Text("Automatic").tag(Updater.automatic)
                Divider()
                ForEach(Region.all) { Text($0.name).tag($0.id) }
            }

            Divider()

            HStack {
                Button("Update Now") { Task { await updater.update() } }.disabled(updater.isUpdating)
                if updater.isUpdating { ProgressView().controlSize(.small) }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 320)
        .onAppear {
            screenSaver.refresh()
            opensAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func row(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) { Text(title).frame(maxWidth: .infinity, alignment: .leading) }
            .toggleStyle(.switch)
            .controlSize(.small)
    }

    @ViewBuilder private var picture: some View {
        if let url = updater.imageURL, let image = NSImage(contentsOf: url) {
            Button {
                if let link = updater.picture?.link { NSWorkspace.shared.open(link) }
            } label: {
                Image(nsImage: image).resizable().aspectRatio(16 / 9, contentMode: .fill)
                    .frame(width: 292, height: 164)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .help("Read about this picture on Bing")
            .accessibilityLabel("Read about this picture on Bing")
        } else {
            RoundedRectangle(cornerRadius: 8).fill(.quaternary).frame(width: 292, height: 164)
        }
    }

    private var schedule: String {
        let next = Schedule.nextChange(after: Date())
        let day = Calendar.current.isDateInToday(next) ? "today" : "tomorrow"
        return "Next picture \(day) at \(next.formatted(date: .omitted, time: .shortened))"
    }

    private func setOpensAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            SMAppService.openSystemSettingsLoginItems()
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func open(_ address: String) {
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
    }
}
