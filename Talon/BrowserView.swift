import SwiftUI
import WebKit

struct BrowserView: View {
    @Environment(Browser.self) private var browser

    var body: some View {
        @Bindable var downloads = browser.downloads
        let tab: BrowserTab = browser.selected

        VStack(spacing: 0) {
            TabStrip()
            AddressBar(tab: tab)
                .id(tab.id)
            ProgressView(value: tab.progress)
                .progressViewStyle(.linear)
                .frame(height: 2)
                .opacity(tab.isLoading ? 1 : 0)
                .accessibilityHidden(!tab.isLoading)
            page(tab)
        }
        .background(Color(.secondarySystemBackground))
        .alert("Download", isPresented: $downloads.isShowingResult) {
        } message: {
            Text(downloads.result)
        }
    }

    private func page(_ tab: BrowserTab) -> some View {
        WebContainer(webView: tab.webView)
            .id(tab.id)
            .ignoresSafeArea(edges: .bottom)
            .overlay {
                if let failure = tab.failure {
                    ContentUnavailableView {
                        Label("Page did not open", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(failure)
                    } actions: {
                        Button("Try Again", action: tab.reload)
                            .buttonStyle(.borderedProminent)
                    }
                    .background(Color(.systemBackground))
                    .ignoresSafeArea(edges: .bottom)
                }
            }
    }
}

private struct WebContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ webView: WKWebView, context: Context) {}
}
