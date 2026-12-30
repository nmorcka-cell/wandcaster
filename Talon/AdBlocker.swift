import Observation
import WebKit

@Observable
final class AdBlocker {
    enum Status { case preparing, ready, failed }

    private(set) var status = Status.preparing
    var isOn: Bool {
        didSet { UserDefaults.standard.set(isOn, forKey: "adBlockerOn") }
    }
    private(set) var allowedSites: Set<String> {
        didSet { UserDefaults.standard.set(Array(allowedSites), forKey: "allowedSites") }
    }
    private var ruleLists: [WKContentRuleList] = []

    init() {
        isOn = UserDefaults.standard.object(forKey: "adBlockerOn") as? Bool ?? true
        allowedSites = Set(UserDefaults.standard.stringArray(forKey: "allowedSites") ?? [])
    }

    func blocks(_ site: String?) -> Bool {
        isOn && !(site.map(allowedSites.contains) ?? false)
    }

    func setBlocking(_ blocks: Bool, on site: String) {
        if blocks { allowedSites.remove(site) } else { allowedSites.insert(site) }
    }

    func apply(to webView: WKWebView, for site: String?) {
        let controller = webView.configuration.userContentController
        controller.removeAllContentRuleLists()
        if blocks(site) {
            ruleLists.forEach(controller.add)
        }
    }

    /// Compiling takes a while the first time each build runs. After that WebKit has it stored.
    func prepare() async {
        guard ruleLists.isEmpty, let store = WKContentRuleListStore.default() else { return }
        status = .preparing
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        let names = ["Ads", "Trackers"]
        do {
            var lists: [WKContentRuleList] = []
            for name in names {
                let identifier = "\(name)-\(build)"
                if let stored = try? await store.contentRuleList(forIdentifier: identifier) {
                    lists.append(stored)
                    continue
                }
                guard let file = Bundle.main.url(forResource: name, withExtension: "json") else {
                    throw CocoaError(.fileNoSuchFile)
                }
                let rules = try String(contentsOf: file, encoding: .utf8)
                if let compiled = try await store.compileContentRuleList(
                    forIdentifier: identifier, encodedContentRuleList: rules
                ) {
                    lists.append(compiled)
                }
            }
            ruleLists = lists
            status = .ready
            for old in await store.availableIdentifiers() ?? [] where !names.contains(where: { old == "\($0)-\(build)" }) {
                try? await store.removeContentRuleList(forIdentifier: old)
            }
        } catch {
            status = .failed
        }
    }
}
