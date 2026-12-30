import Observation
import WebKit

@Observable
final class Browser {
    let adBlocker = AdBlocker()
    let downloads = Downloads()
    private(set) var tabs: [BrowserTab] = []
    private(set) var selected: BrowserTab!

    init() {
        let saved = UserDefaults.standard.stringArray(forKey: "tabs") ?? []
        tabs = saved.compactMap(URL.init(string:)).map { BrowserTab(browser: self, url: $0) }
        let index = UserDefaults.standard.integer(forKey: "selectedTab")
        if tabs.indices.contains(index) {
            select(tabs[index])
        } else {
            open(Address.home)
        }
    }

    func select(_ tab: BrowserTab) {
        selected = tab
        tab.loadIfNeeded()
        save()
    }

    func open(_ url: URL) {
        insert(BrowserTab(browser: self, url: url))
    }

    /// Adds the tab next to the current one and shows it.
    func insert(_ tab: BrowserTab) {
        let index = tabs.firstIndex { $0 === selected }.map { $0 + 1 } ?? tabs.endIndex
        tabs.insert(tab, at: index)
        select(tab)
    }

    func close(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(where: { $0 === tab }) else { return }
        tabs.remove(at: index)
        if tabs.isEmpty {
            open(Address.home)
        } else if tab === selected {
            select(tabs[min(index, tabs.count - 1)])
        } else {
            save()
        }
    }

    func save() {
        UserDefaults.standard.set(tabs.map { ($0.url ?? Address.home).absoluteString }, forKey: "tabs")
        UserDefaults.standard.set(tabs.firstIndex { $0 === selected } ?? 0, forKey: "selectedTab")
    }
}
