import SwiftUI

struct ShieldPanel: View {
    @Environment(Browser.self) private var browser
    let tab: BrowserTab
    @State private var blocksHere = true

    var body: some View {
        @Bindable var blocker = browser.adBlocker

        VStack(alignment: .leading, spacing: 16) {
            Toggle("Block ads and trackers", isOn: $blocker.isOn)
            if let site = tab.url?.site {
                Toggle("Block on \(site)", isOn: $blocksHere)
                    .disabled(!blocker.isOn)
                    .onAppear { blocksHere = !blocker.allowedSites.contains(site) }
                    .onChange(of: blocksHere) { _, blocks in
                        guard blocks == blocker.allowedSites.contains(site) else { return }
                        blocker.setBlocking(blocks, on: site)
                        tab.reload()
                    }
            }
            switch blocker.status {
            case .preparing:
                Label("Getting the ad blocker ready. This takes longer the first time.", systemImage: "hourglass")
            case .failed:
                Label("The ad blocker could not start.", systemImage: "exclamationmark.triangle")
                Button("Try Again") { Task { await blocker.prepare() } }
            case .ready:
                EmptyView()
            }
            Text("Uses EasyList and EasyPrivacy (easylist.to).")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .onChange(of: blocker.isOn) { tab.reload() }
        .padding(20)
        .frame(minWidth: 300, idealWidth: 340)
        .presentationCompactAdaptation(.popover)
    }
}
