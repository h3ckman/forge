# D-39 · Printers: connectors and capabilities

**Status:** Decided (Alex, 2026-12-10, accepting P1 of `reports/2026-12-10-strategy-review.md`) · **Updated:** 2026-12-10 · Supersedes D-04

**Any printer, best on open ones.** Forge reaches a printer through a **connector**, and the app shows what that connector's **capabilities** allow. A Raspberry Pi with Klipper is an upgrade, not a prerequisite (D-03 updated). This makes D-36 true for printers: slicing and records work for every printer from the first launch.

**Why:** Bambu, Creality, Elegoo and Anycubic ship about 87–88% of entry-level printers (CONTEXT, 2026). Many printers already ship Klipper with Moonraker on board (Qidi, Sovol, Elegoo Neptune 4, Snapmaker U1), so Forge's Moonraker code reaches them with no setup. Others have their own local APIs. `PrinterKit` was shaped around Moonraker, and only two app files used its types, so changing now is cheap.

**Tiers, by setup cost**
| Tier | Setup | Connectors | Order |
|---|---|---|---|
| 0 | None | **Export:** Files, a USB-C SD-card reader, the share sheet, AirDrop; the hardware snapshot is recorded anyway | Public beta |
| 1 | Printer on the network | **Moonraker** (stock Klipper printers, any Pi), **OctoPrint**, **PrusaLink**, **Elegoo SDCP**, **Bambu LAN** (Developer Mode only, opt-in) | Moonraker and OctoPrint for the public beta; PrusaLink next; SDCP and Bambu after |
| 2 | A cable or a small board | **USB serial** (Android first; iPad USBDriverKit as a spike), ESP3D-style Wi-Fi boards | After 1.0 |
| 3 | A host | `infra/pi`: Klipper + Moonraker on a Pi, presented as "make your printer a Klipper printer" | Exists |

**Model (`PrinterKit`, MPL-2.0)**
- **`PrinterConnection`,** the core every connector implements: connect, disconnect, connection state, a `PrinterSnapshot` stream, `capabilities`, identity (connector, model, firmware).
- **Capability protocols,** adopted only where real: `FileUploading`, `JobControlling`, `EmergencyStopping` (immediate only; a queued `M112` doesn't qualify), `TemperatureControlling`, `MotionControlling`, `GCodeConsole`, `MacroRunning`, `Webcams`, `ExcludingObjects`, `MaterialSystem` (AMS, CFS, MMU), `JobHistory`. The UI asks for a capability, never for a connector type.
- **`PrinterSnapshot`,** neutral: heaters as a list with roles (nozzle *n*, bed, chamber), job, progress, position, fans, material slots, plus `vendorRaw` for anything else. Klipper object names stay inside the Moonraker connector.
- **A printer record joins three things:** the **machine definition** (bed, kinematics, G-code flavour; from the engine's profile), the **connection** (connector, address; credentials in the Keychain), and the **hardware snapshot** (`hardware.md`). Discovery proposes the machine profile (Moonraker's `axis_maximum`, PrusaLink's printer type, Bambu's model).
- **Discovery:** Bonjour/mDNS (Moonraker, OctoPrint, PrusaLink), SSDP (Bambu), UDP probes (SDCP), plus manual entry and QR codes.
- **Safety per capability:** D-17's preflight asks only what the connector can check (no camera, no camera step), and E-stop appears only with `EmergencyStopping`.
- **A printer conformance kit:** recorded sessions per connector, replayed by a mock, plus shared tests every connector passes. Each new connector is then a self-contained contribution (D-43).

**Rules**
- **Bambu:** only the official LAN-only Developer Mode, behind an opt-in setting that explains the trade-off. Never ship code that defeats Bambu's authorization. Bambu has threatened legal action over that before.
- **Use documented or community-documented APIs only;** record the source and date in the connector's README.
- Remote starts still follow D-17. Moving the printer or starting a print stays an explicit user action on every connector.

Details: `architecture.md` › Printer connectors. Research: `research/market-gaps.md`, `reports/2026-12-10-strategy-review.md` (P1).
