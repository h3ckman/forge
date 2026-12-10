# D-04 · Direct control plane, Moonraker first

**Status:** Proposed · **Updated:** 2026-12-08

App → Moonraker for status, webcam, controls, tunes, files, and upload/print: `server.connection.identify` (type `mobile`) → `printer.objects.subscribe`; `POST /server/files/upload` with `print=true` + SHA-256 `checksum`; `printer.emergency_stop`; `server.webcams.list`; API key or JWT.
