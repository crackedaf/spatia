import SwiftUI

@main
struct PlinthApp: App {
    @State private var catalog = CatalogStore.bundled()
    @State private var router = AppRouter()

    var body: some SwiftUI.Scene {
        WindowGroup {
            RootView()
                .environment(catalog)
                .environment(router)
                .tint(Theme.Palette.ink)
        }
    }
}
