import SwiftUI

@main
struct TalonApp: App {
    @State private var browser: Browser?

    var body: some Scene {
        WindowGroup {
            Group {
                if let browser {
                    BrowserView()
                        .environment(browser)
                        .task { await browser.adBlocker.prepare() }
                } else {
                    // Touching a page crashes UIKit if its web view was made before the app finished starting.
                    Color(.secondarySystemBackground)
                        .ignoresSafeArea()
                        .onAppear { browser = Browser() }
                }
            }
            .tint(Color(.accent))
        }
    }
}
