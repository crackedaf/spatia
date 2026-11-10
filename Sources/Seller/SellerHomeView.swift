import SwiftUI

/// Sell tab: start a listing and see what you've published.
struct SellerHomeView: View {
    @State private var draft = ListingDraft()
    #if DEBUG
    @State private var opensShapeDemo = SellerDemo.requested == "shape"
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
                    Text("Nothing published yet.")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.inkSecondary)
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
