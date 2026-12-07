# Architecture

Spatia's promise is "true size". Most of the design follows from making that promise
checkable: sizes are measured from files, never typed into a label, and tests fail
when a model and its listing disagree.

## Data flow

```
Catalog JSON / seller draft
        │
        ▼
ModelDescription  ← DemoModelFactory (catalog) or ShapeModelBuilder (seller photos)
        │            framework-free meshes from Geometry/
        ▼
AssetBaker ── USDZExporter ──► preview.usdz, full.usdz, poster.png
        │                     manifest.json  (bytes, triangles, measured size)
        ▼
AssetSource (local today, CDN later) ──► ProgressiveModelLoader
        │                                  poster → preview → full
        ▼
ModelViewer (turntable)   ARPlacementView (true size)   AR Quick Look
```

Object Capture and uploads enter at `AssetBaker.ingest`, which takes a finished USDZ,
measures it with RealityKit and renders its poster.

## Decisions

**Meshes are plain Swift.** `MeshData`, the lathe and the box builders don't import any
Apple 3D framework. That keeps the geometry unit-testable: winding, bounds and UVs are
checked directly instead of through a renderer.

**USDZ is written through SceneKit.** An early spike found that RealityKit's
`Entity.write(to:)` produces `.reality` files whatever the extension, and ModelIO can't
write USDZ on iOS. SceneKit's USD writer produces real USDZ that RealityKit loads at the
right scale. All SceneKit use is contained in `USDZExporter`, so it can be swapped out
once RealityKit can export USD.

**Measurements use RealityKit.** `AssetBaker.measure` loads the file in the same engine
the viewer and AR use, so the size a seller sees on the review screen is the size
shoppers get. A published listing takes its dimensions from this measurement, not from
what the seller typed.

**Tiers and budgets.** Every model ships as a poster (shown instantly), a preview
(rotatable while the rest streams) and a full model (used for AR). Each tier has a byte
budget. The manifest records what was actually produced, and the review screen and
debug overlay show both. Nothing displays an estimate.

**The loader never steps down.** `ProgressiveModelLoader` only replaces what's on screen
with a higher tier. If the full model fails it keeps the preview and says so. If a
manifest has no preview (on-device captures), it skips straight to the full model.

**A custom turntable instead of orbit controls.** RealityView's orbit camera frames its
target when the target is assigned, which happens before the model has loaded, and it
cropped tall products. The viewer fits every model into the same sphere and applies its
own drag and pinch through `Turntable`, a small value type with tested limits. AR uses
the true-size model, never the fitted one.

**Dimension guides are 3D.** RealityView attachments aren't available on iOS, so guides
are entities: lines, ticks and camera-facing labels built from the model's own bounds.
The same builder serves the viewer and AR.

**Scale lock in AR.** `ARPlacementState` starts locked at 100%. Pinch only works after
unlocking, the badge shows the current scale, and re-locking snaps back to 100%, so a
scaled product is never mistaken for its real size. The Quick Look fallback sets
`allowsContentScaling = false` for the same reason.

**No RealityView, so AR can show the camera.** Once the app has shown a RealityView,
every AR view opened after it draws black where the camera feed should be, even after the
RealityView is gone. This was confirmed on an iPhone 16 Pro Max running iOS 27.2.1. So
the viewer draws with `ARView` in non-AR mode, and the product page drops it while AR is
open so only one renderer runs at a time. AR uses `ARView` with its own
`ARWorldTrackingConfiguration`. That configuration sets the camera feed as the background
and turns on environment texturing, the LiDAR scene mesh, and people occlusion where the
device supports them. It also reports tracking state and interruptions, which
`ARTrackingStatus` turns into guidance. RealityView on iOS exposes none of these.

**Where files live.** Demo assets can be rebuilt, so they live in Caches. Seller listings
can't, so they live in Application Support. `AssetBaker.forModel` routes by model ID.

## Testing

Unit tests run in the iOS Simulator and cover:

- geometry: outward winding, exact bounds, UV orientation for labels
- true size: every demo model at every detail level matches the catalog to 1 mm, and
  exported USDZ files load in RealityKit at the same size
- the pipeline: tiers, manifests, caching, ingesting finished USDZ files, budgets
- streaming: tier order, failure handling, missing tiers, throttled progress
- interaction state: turntable limits, AR scale lock, AR tracking guidance, capture passes
  and hints
- seller flow: method availability per device, drafts, publishing and persistence

AR placement and Object Capture need a real device. Their logic lives in small types
that are tested here, and the device-only views are thin wrappers around them.
