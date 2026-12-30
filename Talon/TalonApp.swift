import SwiftUI

@main
struct TalonApp: App {
    @State private var browser = Browser()

    var body: some Scene {
        WindowGroup {
            BrowserView()
                .environment(browser)
                .task { await browser.adBlocker.prepare() }
        }
    }
}
