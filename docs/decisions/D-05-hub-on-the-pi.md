# D-05 · Hub on the Pi

**Status:** Proposed (rev 4: storage removed again) · **Updated:** 2026-12-08

1. **Moonraker agent:** watches print state → APNs (D-13); registers `forge_notify` for macros; can expose methods through `server.extensions.request`.
2. **Heavy jobs (HTTP, opt-in):** the free-form AI design loop (D-09), OpenSCAD renders, repair of meshes too big for the device, Orca CLI estimates.
3. **Small push relay:** `POST /v1/notify` lets the Mac helper send "scan ready" to the phone.

No project archive, no sync, no Mac job broker: projects live in iCloud Drive (D-12), and the Mac helper reads them there (D-19). Stack: Python 3.12+, FastAPI, Pydantic v2, SQLite (jobs, devices), Docker on the Pi with CPU caps. OpenAPI-first with a generated Swift client.
