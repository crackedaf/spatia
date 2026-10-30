import SwiftUI

@main
struct PlinthApp: App {
    @State private var catalog = CatalogStore.bundled()

    var body: some SwiftUI.Scene {
        WindowGroup {
            RootView()
                .environment(catalog)
                .tint(Theme.Palette.ink)
        }
    }
}
