import SwiftUI

@main
struct TalonApp: App {
    @State private var browser = Browser()

    var body: some Scene {
        WindowGroup {
            BrowserView()
                .environment(browser)
                .tint(Color(.accent))
                .task { await browser.adBlocker.prepare() }
        }
    }
}
