# 13 · sampo-3d and scenes

**Status:** In progress: one renderer since h3ckman/forge-ios#387; one camera is [Phase 3](phase-3.md)'s step 2b. Left for after the overhaul: scenes, filament materials, the printed look, studio renders ([h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393)) · **Part of:** [the UI overhaul](README.md) · **Size:** L · **Updated:** 2026-12-21

**Outcome:** closed with the UI overhaul on 2026-12-24 ([its outcome](https://github.com/h3ckman/forge/issues/212#issuecomment-8021870552)). What this section planned and the overhaul didn't build is tracked in [h3ckman/forge-ios#393](https://github.com/h3ckman/forge-ios/issues/393).

**Goal:** Every 3D view in Thingforge uses one camera, one gesture set and one renderer. Models look like the thing you'll print, in a scene that suits the moment: the plate for printing, the studio for thumbnails and print cards, a desk or outdoors for fun.

## Today
- **What sampo-3d (0.2.0) has:**
  - a camera, input (touch, Pencil, trackpad, keys; 28 test vectors) and overlays (view cube, axes, scale bar);
  - Rust readers for STL, OBJ, PLY, 3MF and glTF, and USDZ snapshots;
  - a RealityKit product;
  - the wgpu renderer (bed, meshes, G-code, handles and highlights in one pass, GPU picking, 4× MSAA).
- **What the app uses:** only the renderer. Its camera and gestures come from ModelViewer and from SlicerKit's `GCodeKitUI`, which makes three orbit cameras against D-52.
- **What's missing:**
  - **Materials:** none. One colour per mesh, and the app draws every object grey-blue.
  - **Lighting:** one fixed light that follows the camera, copied in the G-code layer.
  - **No** textures, IBL, shadows or environments.
- **Scenes and materials** are step 8 of `wgpu-viewport.md`, not started.

## The name
**Keep the viewport's scope** (decision 9, which kept the name ViewportKit; Alex renamed it sampo-3d on 2026-12-19), and make it true. A viewport is exactly camera + input + overlays + rendering, which is what D-52 asked for: the app adopts `ViewportCamera` and `ViewportInput`, and the other two cameras go.

If we ever give up on that and only use the renderer, rename it after what it does ("RenderKit"). There's no reason to do that now.

## Steps
1. **One camera:** ModelViewer and the G-code preview move onto `ViewportCamera` and `ViewportInput`, with the same gestures and home view everywhere. Remove the old cameras ([12](12-cleanup.md)).
2. **Lighting presets:** in the shared frame data, with one shading function for meshes and G-code: Plate, Studio (soft key and fill) and Daylight.
3. **An environment layer** (ground and backdrop) with these scenes:
   - **Plate** (default): your printer's bed, its size from the profile. The warm floor light uses the `canvas.*` tokens ([02](02-themes-and-appearance.md)).
   - **Studio:** a neutral seamless backdrop with a soft shadow. Used for **thumbnails**, Discover renders and print cards, so every picture in the app matches.
   - **Desk:** a wooden surface, to see the object at home.
   - **Outdoor:** sky and ground light.
4. **Materials,** with PBR-lite per mesh:
   - **filament presets:** matte PLA, silk PLA (sheen), PETG (gloss, slightly translucent), TPU, wood-fill, marble;
   - the **colour comes from the filament profile** or is picked by hand.
5. **The printed look:** shade layer lines at the chosen layer height on the model, so you see "how it'll come out" before slicing. Our signature in 3D.
6. **Offscreen renders:** a `render(model, scene, size) → image` API for thumbnails (the Library, the Quick Look thumbnail extension), Discover and print cards ([08](08-sharing.md)).
7. **Later** (L, after the pass): image-based lighting with downloaded environment maps, and a shadow pass.
8. **The API and the checks:**
   - the C and Swift API;
   - snapshots for each scene and material;
   - a device check at 120 Hz on iPhone 18 Pro.
   - Release sampo-3d, then move the app's pin.

## Done when
- [ ] One camera and gesture set in the plate, the model page, the G-code preview and Quick Look.
- [ ] Plate, Studio, Desk and Outdoor scenes, the filament materials and the printed look are released in sampo-3d.
- [ ] Library and Discover thumbnails are studio renders, and the model page has the scene picker.
- [ ] The device check runs at 120 Hz.
