import SwiftUI

/// Top-level tabs. Shoppers browse and view products in 3D; sellers capture new ones.
struct RootView: View {
    enum Tab: Hashable { case shop, sell }

    @Environment(CatalogStore.self) private var catalog
    @State private var tab: Tab = .shop
    @State private var shopPath: [Product] = []

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack(path: $shopPath) {
                CatalogView()
                    .navigationDestination(for: Product.self) { product in
                        ProductDetailView(product: product)
                    }
            }
            .tabItem { Label("Shop", systemImage: "house") }
            .tag(Tab.shop)

            NavigationStack {
                Text("Capture")
                    .navigationTitle("Sell")
            }
            .tabItem { Label("Sell", systemImage: "camera") }
            .tag(Tab.sell)
        }
        .onOpenURL { url in
            guard let link = DeepLink(url: url) else { return }
            open(link)
        }
        #if DEBUG
        // UI tests and screenshots launch straight into a screen with `-deeplink plinth://…`.
        .task {
            if let value = UserDefaults.standard.string(forKey: "deeplink"),
               let url = URL(string: value), let link = DeepLink(url: url) {
                open(link)
            }
        }
        #endif
    }

    private func open(_ link: DeepLink) {
        switch link {
        case .product(let id):
            guard let product = catalog.product(id: id) else { return }
            tab = .shop
            shopPath = [product]
        case .sell:
            tab = .sell
        }
    }
}

#Preview {
    RootView()
        .environment(CatalogStore.bundled())
}
