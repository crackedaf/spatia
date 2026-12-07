import SwiftUI

/// Shop tab: search, category filters and a grid of products.
struct CatalogView: View {
    @Environment(CatalogStore.self) private var store

    private let columns = [
        GridItem(.flexible(), spacing: Theme.Spacing.m),
        GridItem(.flexible(), spacing: Theme.Spacing.m),
    ]

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                SearchField(text: $store.query)
                categoryChips
                HStack(alignment: .firstTextBaseline) {
                    Text("Ready in 3D")
                        .font(.system(size: 20, weight: .semibold))
                    Spacer()
                    Text("Tap any item to rotate it")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.inkSecondary)
                }
                .padding(.top, Theme.Spacing.xs)

                if let error = store.loadError {
                    ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
                } else if store.visibleProducts.isEmpty {
                    ContentUnavailableView.search(text: store.query)
                } else {
                    LazyVGrid(columns: columns, spacing: Theme.Spacing.m) {
                        ForEach(store.visibleProducts) { product in
                            NavigationLink(value: ProductRoute(product: product)) {
                                ProductCard(product: product)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .background(Theme.Palette.ground)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("spatia")
                    .font(.system(size: 26, weight: .bold))
                    .kerning(-0.5)
                Text("See it at true size before you buy")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.inkSecondary)
            }
            Spacer()
            CircleIconButton(systemImage: "bag", label: "Cart") {}
        }
        .padding(.top, Theme.Spacing.s)
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.s) {
                Chip(title: "All", isSelected: store.selectedCategory == nil) {
                    store.selectedCategory = nil
                }
                ForEach(store.categories) { category in
                    Chip(title: category.title, isSelected: store.selectedCategory == category) {
                        store.selectedCategory = category
                    }
                }
            }
        }
        .scrollClipDisabled()
    }
}

/// Rounded search box matching the catalog header.
struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.Palette.inkSecondary)
                .accessibilityHidden(true)
            TextField("Search lamps, chairs, bags…", text: $text)
                .font(Theme.Typography.body)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.Palette.inkSecondary)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.Palette.hairline))
    }
}

#Preview {
    NavigationStack { CatalogView() }
        .environment(CatalogStore.bundled())
}
