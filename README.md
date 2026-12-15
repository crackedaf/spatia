# Spatia

See a product at its true size before you buy it.

Spatia is an iOS app for shopping in 3D. Shoppers turn a product around, see its real
dimensions, and place it in their room with AR at exactly the size it is. Sellers
capture products with their phone, and the app turns each capture into small,
streamable USDZ files with a measured size and a size budget.

<p>
  <img src="docs/screenshots/1-catalog.jpg" width="180" alt="Catalog">
  <img src="docs/screenshots/2-product-dimensions.jpg" width="180" alt="Product page with measured dimension guides">
  <img src="docs/screenshots/3-debug-overlay.jpg" width="180" alt="Debug overlay with measured tier sizes">
  <img src="docs/screenshots/4-ar-fallback.jpg" width="180" alt="AR fallback on devices without world tracking">
  <img src="docs/screenshots/5-shape-capture.jpg" width="180" alt="Shape + photos capture">
  <img src="docs/screenshots/6-review.jpg" width="180" alt="Seller review with budgets">
  <img width="589" height="1280" alt="cc4324f9-41ff-459c-83fa-824108f86c1c" src="https://github.com/user-attachments/assets/b55da64b-62c6-4e29-82cd-9c17c7a0e607" />

</p>

## What it does

**Shoppers**
- Browse a catalog whose thumbnails are renders of the actual 3D models.
- Rotate and zoom a product on a turntable, with width, height and depth guides
  measured from the model itself.
- Watch the model stream in: a poster image first, then a light preview, then full detail.
- Place the product on a real table or floor at true size. Scale is locked at 100%
  by default; unlocking shows the scale, and re-locking snaps back.
- Fall back to AR Quick Look (with scaling disabled) where Spatia's own AR can't run.
- Open products from links: `spatia://product/<id>` and `spatia://product/<id>/ar`.

**Sellers**
- **Shape + photos**: pick a box or cylinder, type its size, add a photo per side.
  Works on any iPhone. Sides without a photo take the product's average color.
- **Object Capture**: guided scan in up to three passes (eye level, from above,
  flipped), then on-device reconstruction with `PhotogrammetrySession`. Needs LiDAR.
- **Upload a USDZ**: measured and budget-checked like everything else.
- Review the measured size and each file's size against its budget, then publish.

## Measured, not estimated

Every size Spatia shows is measured from a real file. The demo catalog, as built by the
app (one variant each):

| Product | Poster | Preview | Full | Full triangles | Measured size |
|---|---|---|---|---|---|
| Dome Table Lamp | 25.5 KB | 8.9 KB | 82.7 KB | 2,432 | 32 × 48 × 32 cm |
| Low Lounge Chair | 11.6 KB | 12.9 KB | 17.0 KB | 340 | 72 × 78 × 80 cm |
| Canvas Tote | 8.1 KB | 7.9 KB | 7.9 KB | 84 | 40 × 38 × 12 cm |
| Ceramic Planter | 27.3 KB | 8.5 KB | 86.1 KB | 2,560 | 24 × 22 × 24 cm |
| Electric Kettle | 22.8 KB | 12.5 KB | 89.7 KB | 2,608 | 24 × 25 × 17 cm |
| Counter Stool | 12.7 KB | 12.3 KB | 23.4 KB | 560 | 36 × 65 × 36 cm |

Budgets are poster ≤ 60 KB, preview ≤ 150 KB, full ≤ 1.5 MB. A test bakes every demo
product and fails if any file goes over, and another fails if any model's measured size
drifts from the catalog by more than a millimetre. A textured seller box built from six
600 px generated label images came out at 269 KB for the full tier; real photos will differ.

The demo products are deliberately simple geometry, so these numbers say more about
the pipeline than about real scanned products. Object Capture output will be larger.

## How it's built

SwiftUI, RealityKit and ARKit, iOS 18+. No third-party dependencies.

```
Sources/
  App/            entry point, tabs, deep links, router
  DesignSystem/   tokens and shared components
  Catalog/        product model, catalog store, grid
  Geometry/       framework-free meshes: lathe, box, bounds
  Models/         model description, demo products
  Assets/         USDZ export, posters, baking, manifest, budgets
  Streaming/      asset sources, progressive loader, debug overlay
  Viewer/         RealityKit turntable viewer, dimension guides, product page
  AR/             true-size placement, Quick Look fallback
  Seller/         drafts, capture methods, shape builder, Object Capture,
                  reconstruction, review, publishing
Tests/            unit tests for all of the above
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the decisions behind it.

## Build and test

The Xcode project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
xcodegen generate
xcodebuild test -project Spatia.xcodeproj -scheme Spatia \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Requires Xcode 26. 88 unit tests cover geometry, true-size integrity, the asset
pipeline, progressive loading, AR scale locking, capture guidance and publishing.

### What runs where

| Feature | Simulator | iPhone | iPhone Pro / iPad Pro (LiDAR) |
|---|---|---|---|
| Catalog, 3D viewer, streaming | ✓ | ✓ | ✓ |
| AR placement | Quick Look fallback | ✓ | ✓ |
| Shape + photos | photo library | ✓ | ✓ |
| Object Capture + reconstruction | — | — | ✓ |

### Debug hooks

Debug builds accept launch arguments for screenshots and UI tests:

- `-deeplink spatia://product/lamp-dome` opens a screen directly.
- `-showsAssetDebug YES` shows the asset overlay (or triple-tap the 3D stage).
- `-networkProfile slow3G` simulates a slow connection (`instant`, `fast4G`, `slow3G`).
- `-sellerDemo shape` or `-sellerDemo review` opens the seller flow with labelled demo photos.

## Not done yet

- A preview tier for scanned and uploaded models. iOS reconstructs at one detail level;
  making a lighter version needs decimation, which belongs on a server.
- A real backend and CDN. `AssetSource` is the seam: today it serves baked files
  locally, with optional simulated network conditions.
- GLB/Draco/KTX2 delivery for web and Android shoppers.
- The status bar stays dark over the product page's dark stage.
