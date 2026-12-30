// Runs on a Mac: checks the address bar rules, and that WebKit accepts the block rules and uses them.
import WebKit

@main
struct Check {
    @MainActor
    static func main() async throws {
        let addresses = [
            "example.com": "https://example.com",
            "example.com/a?b=c": "https://example.com/a?b=c",
            "http://example.com": "http://example.com",
            "localhost:8080": "http://localhost:8080",
            "192.168.1.1": "http://192.168.1.1",
            "swift language": "https://www.google.com/search?q=swift%20language",
            "c++ & c": "https://www.google.com/search?q=c%2B%2B%20%26%20c",
            "3.14": "https://www.google.com/search?q=3.14",
            "javascript:alert(1)": "https://www.google.com/search?q=javascript:alert(1)",
            "me@example.com": "https://www.google.com/search?q=me@example.com",
        ]
        for (input, expected) in addresses {
            expect(Address.url(for: input).absoluteString == expected, "\(input) -> \(Address.url(for: input))")
        }

        let ad = "fetch('https://googleads.g.doubleclick.net/pagead/id', {mode: 'no-cors'})"
        let open = try await page("https://www.google.com/")
        expect(await loads(ad, in: open), "the test ad loads without the blocker")
        expect(try await isHidden(in: open) == false, "a search ad shows without the blocker")

        let controller = WKUserContentController()
        for name in ["Ads", "Trackers"] {
            let start = Date.now
            let rules = try String(contentsOfFile: "Talon/\(name).json", encoding: .utf8)
            let list = try await WKContentRuleListStore.default()
                .compileContentRuleList(forIdentifier: name, encodedContentRuleList: rules)
            controller.add(list!)
            print("\(name) compiled in \(Date.now.timeIntervalSince(start)) s")
        }
        let blocked = try await page("https://www.google.com/", controller)
        expect(await !loads(ad, in: blocked), "the test ad is blocked")
        expect(await loads("fetch('/favicon.ico')", in: blocked), "normal files still load")
        expect(try await isHidden(in: blocked), "a search ad is hidden")
        print("All checks passed")
    }

    @MainActor
    static func page(_ address: String, _ controller: WKUserContentController = .init()) async throws -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController = controller
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 800, height: 600), configuration: configuration)
        webView.load(URLRequest(url: URL(string: address)!))
        repeat { try await Task.sleep(for: .milliseconds(200)) } while webView.isLoading
        expect(webView.url?.host() == "www.google.com", "opened \(webView.url?.absoluteString ?? "nothing")")
        return webView
    }

    @MainActor
    static func loads(_ request: String, in webView: WKWebView) async -> Bool {
        (try? await webView.callAsyncJavaScript("await \(request); return true", contentWorld: .defaultClient)) != nil
    }

    @MainActor
    static func isHidden(in webView: WKWebView) async throws -> Bool {
        try await webView.callAsyncJavaScript("""
            const ad = document.createElement('div')
            ad.id = 'tads'
            ad.setAttribute('aria-label', 'Ads')
            document.body.append(ad)
            await new Promise(done => setTimeout(done, 500))
            return getComputedStyle(ad).display === 'none'
            """, contentWorld: .defaultClient) as? Bool ?? false
    }

    static func expect(_ passed: Bool, _ what: String) {
        print(passed ? "ok  " : "FAIL", what)
        if !passed { exit(1) }
    }
}
