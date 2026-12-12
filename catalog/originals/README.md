# Thingforge Originals: the models

_Original models Discover lists in [`../originals.json`](../originals.json) as files (D-33): our own designs, built from [`build.py`](build.py) so every one can be rebuilt and changed. Models and pictures are CC BY-NC-SA 4.0, the scripts MPL-2.0 ([`LICENSE.md`](LICENSE.md)). Simple shapes the apps build on the device from a recipe (`shape`) stay in `originals.json` without files._

| Folder | What it holds |
|---|---|
| [`build.py`](build.py) | One function per model on Manifold (the geometry kernel the apps use, Apache-2.0, a build-time tool only): writes the STL and the picture, checks each part is a closed solid standing on Z = 0 that fits the 235 × 235 × 250 mm bed |
| [`slice.py`](slice.py) | Slices each model with OrcaSlicer's command line at the reference settings and writes `printing.time` and `printing.weight` into `originals.json` |
| `models/` | The STL files the apps download (millimetres, Z up, centred) |
| `images/` | The pictures Discover shows, 800 × 800 |

## Rebuilding
```bash
uv run catalog/originals/build.py              # every model, or name some: build.py vase-twist
python3 catalog/originals/slice.py --profiles <OrcaSlicer source>/resources/profiles
```
`build.py` carries its dependencies in its header (`uv run` installs them). The build is deterministic: random textures use fixed seeds. `slice.py` needs OrcaSlicer 2.5.x installed (or `ORCA=<path>`) and a source checkout of the same version for its presets, since the app keeps them in a compressed bundle.

**Reference settings:** Creality Ender-3 Pro, 0.4 mm nozzle, Klipper, Orca's Generic PLA, the layer height each item names (0.12 mm unless the model wants otherwise; vases 0.20 mm in spiral vase mode). The time and weight are Orca's estimates until an item is printed and marked `printing.tested`.

## Adding a model
1. **Ours only:** an original design, not a copy or a lookalike of someone else's model, character or brand. Open standards (Gridfinity's grid) are fine with our own geometry.
2. **Printable as it comes:** no supports where the design allows, nothing thinner than two lines (0.8 mm) or a gap under 0.5 mm, flat bottoms, parts laid out on the bed in their print orientation.
3. Add a function with `@model("<key>")` to `build.py`, a line to `REFERENCE` in `slice.py`, and the item to `originals.json` with `encoding` and `image` pointing at `https://raw.githubusercontent.com/h3ckman/forge/main/catalog/originals/…`, `size`, `printing` (material, nozzle, parts, settings, notes) and `dateCreated`.
4. Run both scripts, look at the picture, and run `tools/spec/check.py`. After the merge, forge-ios picks the list up with `sync-catalog.py`.
