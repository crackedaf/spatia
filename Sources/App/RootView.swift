import SwiftUI

/// A product page on the shop stack. The AR intent travels with the route so a deep link
/// into AR reaches the page that is pushed.
struct ProductRoute: Hashable {
    let product: Product
    var opensAR = false
}

/// Top-level tabs. Shoppers browse and view products in 3D; sellers capture new ones.
struct RootView: View {
    enum Tab: Hashable { case shop, sell }

    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    /// Rebuilt after publishing so the seller flow starts fresh.
    @State private var sellFlowID = UUID()
    @State private var tab: Tab = .shop
    @State private var shopPath: [ProductRoute] = []

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack(path: $shopPath) {
                CatalogView()
                    .navigationDestination(for: ProductRoute.self) { route in
                        ProductDetailView(product: route.product, opensARWhenReady: route.opensAR)
                    }
            }
            .tabItem { Label("Shop", systemImage: "house") }
            .tag(Tab.shop)

            NavigationStack {
                SellerHomeView()
            }
            .id(sellFlowID)
            .tabItem { Label("Sell", systemImage: "camera") }
            .tag(Tab.sell)
        }
        .onChange(of: router.pending) { _, link in
            guard let link else { return }
            router.pending = nil
            open(link)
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
        case .product(let id), .productInAR(let id):
            guard let product = catalog.product(id: id) else { return }
            if tab == .sell { sellFlowID = UUID() }
            tab = .shop
            shopPath = [ProductRoute(product: product, opensAR: link == .productInAR(id: id))]
        case .sell:
            tab = .sell
        }
    }
}

#Preview {
    RootView()
        .environment(CatalogStore.bundled())
        .environment(AppRouter())
}
