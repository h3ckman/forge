# D-03 · Printer host: Klipper + Moonraker

**Status:** Decided · **Updated:** 2026-12-08

Alex approved flashing Klipper in Phase 0 (2026-12-08).

| | Klipper + Moonraker | Marlin (+ OctoPrint) |
|---|---|---|
| Integration surface | Moonraker: documented JSON-RPC over WebSocket, plus HTTP, MQTT, and a Unix socket. API version reported by `server.info` | Marlin only speaks serial G-code. OctoPrint adds REST + push on top by parsing serial text |
| Live state | Subscribe to any Klipper printer object and receive pushed `notify_status_update` diffs | Host polls/parses temperature, position, and progress reports |
| Extending it | **Agents** register JSON-RPC methods that clients call through Moonraker, broadcast events, and register remote methods that G-code macros call. Jinja2 macros on the Klipper side | OctoPrint plugins. Firmware features need a recompile |
| Changing behavior | Edit `printer.cfg`, restart. No flashing | Edit `Configuration.h`, rebuild, reflash |
| App data on the printer | Moonraker database namespaces | OctoPrint plugin settings |
| Standalone | Needs the Pi for every print | Prints from SD + LCD with no host |

The V1.1.5's ATmega1284P is supported (Klipper's Ender 3 2018 config). A 16 MHz AVR benchmarks at ~157K steps/s (1 stepper) / ~99K (3), plenty at 16× microstepping. Save the Marlin `.hex` and an `M503` dump before flashing (rollback). OctoPrint on Marlin is only the fallback if flashing fails.
