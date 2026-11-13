import SwiftUI

/// Sell tab: start a listing and see what you've published.
struct SellerHomeView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    @State private var draft = ListingDraft()
    #if DEBUG
    @State private var opensShapeDemo = ["shape", "review"].contains(SellerDemo.requested ?? "")
    #endif

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("Sell in 3D")
                        .font(Theme.Typography.display)
                    Text("Shoppers buy with confidence when they can see your product at its real size. Capturing one takes a few minutes with your phone.")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.inkSecondary)
                }
                NavigationLink {
                    DraftFormView(draft: $draft)
                } label: {
                    Label("New listing", systemImage: "plus")
                }
                .buttonStyle(.primary)

                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Text("Your listings")
                        .font(Theme.Typography.headline)
                    if catalog.published.isEmpty {
                        Text("Nothing published yet.")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.inkSecondary)
                    }
                    ForEach(catalog.published) { product in
                        Button {
                            router.open(.product(id: product.id))
                        } label: {
                            HStack(spacing: Theme.Spacing.m) {
                                ProductThumbnail(product: product)
                                    .frame(width: 56, height: 56)
                                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(product.name).font(.system(size: 15, weight: .semibold))
                                    Text("\(product.dimensions.formatted) · \(product.formattedPrice)")
                                        .font(Theme.Typography.caption)
                                        .foregroundStyle(Theme.Palette.inkSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Theme.Palette.inkSecondary)
                            }
                            .padding(10)
                            .background(Theme.Palette.surface, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(Theme.Spacing.xl)
        }
        .background(Theme.Palette.ground)
        .foregroundStyle(Theme.Palette.ink)
        #if DEBUG
        .navigationDestination(isPresented: $opensShapeDemo) {
            ShapeCaptureView(draft: SellerDemo.draft)
        }
        #endif
    }
}

/// Name, category and price before capture.
struct DraftFormView: View {
    @Binding var draft: ListingDraft

    var body: some View {
        Form {
            Section("Product") {
                TextField("Name", text: $draft.name)
                TextField("Short description", text: $draft.subtitle)
                Picker("Category", selection: $draft.category) {
                    ForEach(Category.allCases) { Text($0.title).tag($0) }
                }
            }
            Section("Price") {
                TextField("Price in rupees", value: $draft.price, format: .number)
                    .keyboardType(.numberPad)
            }
            Section {
                NavigationLink("Continue to 3D capture") {
                    CaptureMethodView(draft: draft)
                }
                .disabled(!draft.isComplete)
            } footer: {
                if !draft.isComplete {
                    Text("Add a name and a price to continue.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.Palette.ground)
        .navigationTitle("New listing")
        .navigationBarTitleDisplayMode(.inline)
    }
}
