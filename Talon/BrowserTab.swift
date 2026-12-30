import Combine
import Observation
import WebKit

@Observable
final class BrowserTab: NSObject, Identifiable {
    let id = UUID()
    let webView: WKWebView
    private(set) var title = ""
    private(set) var url: URL?
    private(set) var progress = 0.0
    private(set) var isLoading = false
    private(set) var canGoBack = false
    private(set) var canGoForward = false
    /// Why the last page did not open, or nil.
    var failure: String?

    @ObservationIgnored let browser: Browser
    @ObservationIgnored private var needsLoad: Bool
    @ObservationIgnored private var subscriptions: Set<AnyCancellable> = []

    /// Pass WebKit's own configuration when a page opens this tab. WebKit then loads the page itself.
    init(browser: Browser, url: URL?, configuration: WKWebViewConfiguration = WKWebViewConfiguration()) {
        self.browser = browser
        self.url = url
        needsLoad = url != nil

        // A page's new tab shares the old tab's rule lists unless it gets its own controller.
        configuration.userContentController = WKUserContentController()
        configuration.allowsInlineMediaPlayback = true
        configuration.preferences.isElementFullscreenEnabled = true
        // Sites such as Google serve reduced pages to a web view that does not say it is Safari.
        configuration.applicationNameForUserAgent = UIDevice.current.userInterfaceIdiom == .pad
            ? "Version/26.0 Safari/605.1.15"
            : "Version/26.0 Mobile/15E148 Safari/604.1"
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        browser.adBlocker.apply(to: webView, for: url?.site)

        webView.publisher(for: \.title).sink { [weak self] in self?.title = $0 ?? "" }.store(in: &subscriptions)
        webView.publisher(for: \.estimatedProgress).sink { [weak self] in self?.progress = $0 }.store(in: &subscriptions)
        webView.publisher(for: \.isLoading).sink { [weak self] in self?.isLoading = $0 }.store(in: &subscriptions)
        webView.publisher(for: \.canGoBack).sink { [weak self] in self?.canGoBack = $0 }.store(in: &subscriptions)
        webView.publisher(for: \.canGoForward).sink { [weak self] in self?.canGoForward = $0 }.store(in: &subscriptions)
        webView.publisher(for: \.url).sink { [weak self] newURL in
            guard let self, let newURL else { return }
            self.url = newURL
            self.browser.save()
        }.store(in: &subscriptions)
    }

    func load(_ url: URL) {
        needsLoad = false
        failure = nil
        self.url = url
        webView.load(URLRequest(url: url))
    }

    /// Restored tabs load only when they are first shown.
    func loadIfNeeded() {
        if needsLoad, let url { load(url) }
    }

    func reload() {
        if failure == nil, webView.url != nil {
            webView.reload()
        } else if let url {
            load(url)
        }
    }

    func fail(with error: any Error) {
        let error = error as NSError
        // Not failures: a load replaced by another one, and a load that became a download.
        if error.code == NSURLErrorCancelled || (error.domain == "WebKitErrorDomain" && error.code == 102) { return }
        if let failedURL = error.userInfo[NSURLErrorFailingURLErrorKey] as? URL { url = failedURL }
        failure = error.localizedDescription
    }
}
