# D-17 · Remote-start safety

**Status:** Proposed · **Updated:** 2026-12-10

Preflight sheet before any start (printer ready/idle, temps near ambient, "bed is clear" and "filament loaded" checkboxes, latest webcam frame). Optional Face ID off the home network. Klipper's `verify_heater` stays at defaults; smoke detector near the printer.

**Update (2026-12-10, D-39):** the preflight is built from the connector's capabilities. Checks the connector can't make (no camera, no temperature readings, export only) are left out or become plain confirmations, and E-stop shows only when the connector's stop is immediate.
