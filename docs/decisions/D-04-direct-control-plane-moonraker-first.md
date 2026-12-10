# D-04 · Direct control plane, Moonraker first

**Status:** **Superseded** by D-39 (2026-12-10) · **Updated:** 2026-12-10

App → Moonraker for status, webcam, controls, tunes, files, and upload/print: `server.connection.identify` (type `mobile`) → `printer.objects.subscribe`; `POST /server/files/upload` with `print=true` + SHA-256 `checksum`; `printer.emergency_stop`; `server.webcams.list`; API key or JWT.

**Superseded (2026-12-10):** Moonraker remains the first and richest connector, but the app no longer talks in Moonraker's terms. `PrinterHost` becomes `PrinterConnection` plus capability protocols, with a neutral `PrinterSnapshot` (D-39).
