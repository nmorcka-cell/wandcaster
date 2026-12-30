import SwiftUI

struct TabStrip: View {
    @Environment(Browser.self) private var browser

    var body: some View {
        HStack(spacing: 4) {
            ScrollViewReader { scroller in
                ScrollView(.horizontal) {
                    HStack(spacing: 4) {
                        ForEach(browser.tabs) { tab in
                            TabPill(tab: tab, isSelected: tab === browser.selected)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .onChange(of: browser.selected.id) { _, id in
                    scroller.scrollTo(id)
                }
            }
            Button("New Tab", systemImage: "plus") { browser.open(Address.home) }
                .labelStyle(.iconOnly)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
                .keyboardShortcut("t")
        }
        .padding(.horizontal, 8)
        // Keeps the tabs clear of the window buttons when the iPad app is in a window.
        .containerCornerOffset(.leading, sizeToFit: true)
    }
}

private struct TabPill: View {
    @Environment(Browser.self) private var browser
    let tab: BrowserTab
    let isSelected: Bool

    private var name: String {
        tab.title.isEmpty ? tab.url?.site ?? String(localized: "New Tab") : tab.title
    }

    var body: some View {
        HStack(spacing: 0) {
            Button { browser.select(tab) } label: {
                Text(name)
                    .font(.subheadline)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 14)
                    .frame(maxHeight: .infinity)
                    .contentShape(.rect)
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            Button("Close \(name)", systemImage: "xmark") { browser.close(tab) }
                .labelStyle(.iconOnly)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .frame(width: 40, height: 40)
                .contentShape(.rect)
                .keyboardShortcut(isSelected ? KeyboardShortcut("w") : nil)
        }
        .buttonStyle(.plain)
        .frame(width: 200, height: 40)
        .background(isSelected ? Color(.systemBackground) : .clear, in: .capsule)
    }
}
