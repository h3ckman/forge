# Scanning: getting printable detail out of an iPhone

_Capture starts from the Create tab's camera and fuses with measurements and AI (D-45)._

_Status: proposed (D-08, D-19). Written 2026-12-08 in answer to "Is LiDAR enough for detailed objects, or do we combine LiDAR with photo analysis?"_

## Short answer
- **LiDAR alone: no.** It's built for rooms, furniture, and AR. Fine detail on a desk-sized object is beyond it.
- **LiDAR + photos: yes, and Object Capture already does exactly that.** Photos carry the detail; LiDAR adds real-world scale and helps on plain, low-texture surfaces.
- **The real limiter is where the model gets reconstructed.** The phone reconstructs only at `.reduced` detail. For detailed parts, capture on the phone and reconstruct on the Mac at `.raw`/`.full`.
- **Very small objects (D&D minis)** are at the edge of what photogrammetry does well: turntable + close-focus photos + Mac `.raw`. A structured-light desktop scanner is the hardware answer if that isn't enough.

## The sensors, compared
| Source | What it really gives you | Good for | Not good for |
|---|---|---|---|
| **Rear LiDAR** | Depth map of 256×192 at 60 Hz, interpolated with the RGB image from a sparse grid of laser points (24×24 ≈ 576) | Scale, coarse shape, filling low-texture surfaces, AR | Fine detail, small objects, close range |
| **Rear cameras (photogrammetry)** | 48 MP images; detail limited by focus, lighting, surface texture, and how many good views you take | Detail on textured objects; the backbone of Object Capture | Shiny, transparent, or plain single-color surfaces (unless prepped) |
| **Front TrueDepth** | IR dot projector + IR cameras, 640×480, works from ~15 cm and is most accurate within ~30 cm (vendor figures) | Faces, hands, small desktop objects in third-party apps | Not used by Object Capture; awkward (the screen faces away from you) |
| **Object Capture (guided)** | Fuses the photos with the LiDAR point cloud; the point cloud is stored in the captured images; gives a real-scale model | Most objects, hand-sized and up | Tiny parts; detail capped by on-device reconstruction |
| **Structured-light desktop scanner** (e.g., Creality's CR-Scan line) | Projected patterns + calibrated cameras, built for small detailed objects | Minis, mechanical parts needing fit | Costs money; separate workflow |

## What actually limits detail
1. **On-device reconstruction is `.reduced` only** (<50k triangles). The lower levels lean on texture, normal, and ambient-occlusion maps to *look* detailed on screen. A printer ignores textures; only geometry prints.
2. **The Mac reconstructs at `.full` (<250k triangles) or `.raw` (up to ~30M triangles)**, which is geometry at the highest resolution the photos allow and meant for export to 3D tools. That's the level that turns photo detail into printable shape.
3. **Object size vs. image coverage.** A 28 mm mini fills little of the frame unless you shoot close with good focus; detail scales with pixels on the object and the number of sharp, overlapping views.
4. **Surface.** Shiny, dark, transparent, or featureless parts confuse photogrammetry. Matte them (painter's tape, chalk, scanning/developer spray) or add texture marks.
5. **The printer.** A 0.4 mm nozzle can't reproduce features much finer than its line width (0.12 mm layers help in Z only). Aim for scans good to a few tenths of a millimeter; beyond that you're capturing detail the Ender can't print.

## Recommended strategy by object
Rules of thumb; validate in spikes S2 and S8.

| Object | Capture | Reconstruct | Scale |
|---|---|---|---|
| Hand-sized and up (≳10 cm), moderate detail | Guided Object Capture | On device (`.reduced`) may be enough; Mac `.full` for crisp edges | From the LiDAR-assisted capture; caliper check |
| Small parts (~3–10 cm), fit-critical | Guided, over-capture on | Mac `.raw` → decimate | Caliper check (mandatory for fits) |
| Minis and tiny detail (<~3 cm) | Turntable, fixed camera, close focus, locked exposure, 2–3 rings + flipped pass | Mac `.raw` | Calipers, or scale transfer (below) |
| Shiny / dark / plain parts | Prep the surface first, then any of the above | Same | Same |

## The "best of both" pipeline (what we'll build)
1. **Capture on the phone** with `ObjectCaptureSession`: photos + LiDAR point cloud; over-capture on for detailed mode; checkpoint directory kept.
2. **Coverage check on the phone**: quick `.reduced` reconstruction before you pack up the object.
3. **Detail on the Mac** (D-19): the capture syncs through iCloud Drive; the Mac helper reconstructs `.raw` (or `.full`) and writes the model next to it. Captures are big (hundreds of MB with over-capture) and count against iCloud storage; the app offers to delete the images once the Mac model exists.
4. **Scale:**
   - Guided captures inherit LiDAR-assisted real-world scale; confirm with one caliper measurement.
   - Turntable captures have no metric scale: enter a caliper value, **or use scale transfer**: also take a 30-second guided LiDAR scan, then auto-align (ICP) and rescale the detailed model to it. Detail from the turntable, scale from LiDAR. This is the "best of both" combination worth building beyond what Apple gives us.
5. **Repair and decimate** (on device first; the hub for meshes too big or broken for the device): watertight, remove the floor/base plane, fill holes, decimate to the slicing triangle budget (a few hundred thousand triangles per object is plenty for a 0.4 mm nozzle; SlicerKit `docs/on-device.md`), orient flat side down.
6. **Print a test** and compare a measured feature; record the result in the project's print notes.

## What won't help (for printing)
- **LiDAR-only scanning apps / ARKit scene reconstruction**: room-scale meshes, too coarse for objects.
- **Gaussian splats**: photoreal to look at (RealityKit can render them) but not solid geometry; you'd need a meshing step and would land back at photogrammetry quality.
- **AI image-to-3D for replicas**: plausible shapes, not measurements. Fine for decorative pieces (Phase 6), wrong for parts that must fit.

## Capture checklist (also shown in the app)
- Soft, even light (bounce off a wall); no harsh shadows.
- Plain background that contrasts with the object.
- Matte the surface if shiny/dark/plain; add small texture marks if needed.
- Lock focus and exposure; don't change zoom mid-capture.
- Overlap generously: one shot per 15° click on the turntable (24 per ring), 2–3 rings at different heights, then a flipped pass for the bottom.
- Keep the object still (guided mode) or the camera still (turntable mode), never both moving.

## Mac helper (D-19) in one paragraph
A small Swift app in `apps/mac-helper`, starting from Apple's photogrammetry command-line sample. It watches the projects folder on the Mac (Alex's `~/Documents/Interests/3d Printing`) for captures whose `request.json` asks for detail. It downloads any evicted files, runs `PhotogrammetrySession` at `.raw` (or `.full`) using the capture's checkpoint when present, and writes `model_raw.usdz` + `status.json` into the same folder. It can ask the hub to push "scan ready". The phone continues with conversion, scale, repair, and slicing. If the Mac is asleep, the capture waits. Set Finder's **Keep Downloaded** on that folder so captures arrive without a manual download.

## Spikes
- **S2:** USDZ → STL units and axes; scale error of guided LiDAR captures on a 20 mm cube, the 30 mm d20, and a hand-sized object.
- **S8:** the same captures reconstructed on the Mac at `.full` and `.raw`: visible detail, measured error, time, memory; then one mini via turntable.

## Sources
- Apple: detail levels and triangle budgets: https://developer.apple.com/documentation/realitykit/photogrammetrysession/request/detail
- Apple: ObjectCaptureSession (transfer images to a Mac or reconstruct on device): https://developer.apple.com/documentation/realitykit/objectcapturesession
- Apple forums: LiDAR point cloud stored in captured images; no public point-cloud input: https://developer.apple.com/forums/thread/840946
- Apple forums: LiDAR depth map 256×192 from 576 laser points: https://developer.apple.com/forums/thread/688791
- Structure (vendor comparison of TrueDepth vs LiDAR): https://structure.io/blog/which-scanner-is-best-truedepth-vs-lidar-vs-structure-sensor-3-/
- WWDC23 "Meet Object Capture for iOS" (LiDAR for low-texture objects, guided capture): https://developer.apple.com/videos/play/wwdc2023/10191/
