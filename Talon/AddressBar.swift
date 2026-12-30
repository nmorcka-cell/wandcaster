import SwiftUI

struct AddressBar: View {
    @Environment(Browser.self) private var browser
    let tab: BrowserTab
    @State private var text = ""
    @State private var isShowingShield = false
    @FocusState private var isEditing: Bool

    var body: some View {
        HStack(spacing: 4) {
            Button("Back", systemImage: "chevron.left") { tab.webView.goBack() }
                .disabled(!tab.canGoBack)
            Button("Forward", systemImage: "chevron.right") { tab.webView.goForward() }
                .disabled(!tab.canGoForward)
            field
            ShareLink(item: tab.url ?? Address.home)
        }
        .buttonStyle(IconButtonStyle())
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
        .background {
            Button("Edit Address") { isEditing = true }
                .keyboardShortcut("l")
                .hidden()
        }
    }

    private var field: some View {
        HStack(spacing: 0) {
            shield
            TextField("Search Google or type a website", text: $text)
                .focused($isEditing)
                .keyboardType(.webSearch)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit(go)
                .accessibilityIdentifier("address")
            if tab.isLoading {
                Button("Stop", systemImage: "xmark") { tab.webView.stopLoading() }
            } else {
                Button("Reload", systemImage: "arrow.clockwise", action: tab.reload)
                    .keyboardShortcut("r")
            }
        }
        .background(Color(.systemBackground), in: .capsule)
        .onChange(of: isEditing) { _, isEditing in
            showAddress()
            guard isEditing else { return }
            // Waits for the whole address to be in the field. A TextSelection can outlive its text and crash.
            Task { UIApplication.shared.sendAction(#selector(UIResponder.selectAll), to: nil, from: nil, for: nil) }
        }
        .onChange(of: tab.url, initial: true) {
            if !isEditing { showAddress() }
        }
    }

    private var shield: some View {
        let isBlocking = browser.adBlocker.status == .ready && browser.adBlocker.blocks(tab.url?.site)
        return Button("Ad Blocker", systemImage: isBlocking ? "checkmark.shield.fill" : "shield.slash") {
            isShowingShield = true
        }
        .tint(isBlocking ? nil : .secondary)
        .accessibilityValue(isBlocking ? "On" : "Off")
        .popover(isPresented: $isShowingShield) {
            ShieldPanel(tab: tab)
        }
    }

    /// The whole address while editing, only the site otherwise.
    private func showAddress() {
        text = (isEditing ? tab.url?.absoluteString : tab.url?.site) ?? ""
    }

    private func go() {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let url = Address.url(for: text)
        isEditing = false
        tab.load(url)
    }
}
