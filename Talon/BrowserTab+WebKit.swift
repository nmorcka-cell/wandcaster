import WebKit

extension BrowserTab: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let target = action.request.url, let scheme = target.scheme?.lowercased() else { return .cancel }
        guard ["http", "https", "about", "blob", "data"].contains(scheme) else {
            // Mail, phone and app links open their app, but only when the person tapped them.
            if action.navigationType == .linkActivated { await UIApplication.shared.open(target) }
            return .cancel
        }
        if action.shouldPerformDownload { return .download }
        if action.targetFrame?.isMainFrame == true {
            browser.adBlocker.apply(to: webView, for: target.site)
        }
        return .allow
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        let disposition = (response.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition")
        let isAttachment = disposition?.lowercased().hasPrefix("attachment") ?? false
        return response.canShowMIMEType && !isAttachment ? .allow : .download
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = browser.downloads
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = browser.downloads
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        failure = nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        fail(with: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        fail(with: error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        failure = String(localized: "This page stopped working, usually because it used too much memory.")
    }
}

extension BrowserTab: WKUIDelegate {
    func webView(
        _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction, windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        let tab = BrowserTab(browser: browser, url: nil, configuration: configuration)
        browser.insert(tab)
        return tab.webView
    }

    func webViewDidClose(_ webView: WKWebView) {
        browser.close(self)
    }

    func webView(
        _ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo
    ) async {
        _ = await ask(message, from: frame, canCancel: false)
    }

    func webView(
        _ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo
    ) async -> Bool {
        await ask(message, from: frame) != nil
    }

    func webView(
        _ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
        initiatedByFrame frame: WKFrameInfo
    ) async -> String? {
        await ask(prompt, from: frame, defaultText: defaultText ?? "")
    }

    /// Returns the text typed (empty without a text field), or nil if cancelled or if the tab is not on screen.
    private func ask(
        _ message: String, from frame: WKFrameInfo, defaultText: String? = nil, canCancel: Bool = true
    ) async -> String? {
        guard var presenter = webView.window?.rootViewController else { return nil }
        while let next = presenter.presentedViewController { presenter = next }
        guard !presenter.isBeingDismissed, !(presenter is UIAlertController) else { return nil }
        return await withCheckedContinuation { continuation in
            let alert = UIAlertController(title: frame.securityOrigin.host, message: message, preferredStyle: .alert)
            if let defaultText {
                alert.addTextField { $0.text = defaultText }
            }
            if canCancel {
                alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel) { _ in
                    continuation.resume(returning: nil)
                })
            }
            alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default) { [weak alert] _ in
                continuation.resume(returning: alert?.textFields?.first?.text ?? "")
            })
            presenter.present(alert, animated: true)
        }
    }
}
