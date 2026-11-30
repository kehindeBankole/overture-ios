import SwiftUI

@main
struct AIDatingApp: App {
    init() {
        NavigationBarAppearance.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(Palette.accent)
        }
    }
}
