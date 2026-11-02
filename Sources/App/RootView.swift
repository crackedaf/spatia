import SwiftUI

/// Top-level tabs. Shoppers browse and view products in 3D; sellers capture new ones.
struct RootView: View {
    enum Tab: Hashable { case shop, sell }

    @State private var tab: Tab = .shop

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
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
    }
}

#Preview {
    RootView()
        .environment(CatalogStore.bundled())
}
