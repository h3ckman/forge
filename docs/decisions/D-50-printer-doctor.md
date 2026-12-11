# D-50 · Printer doctor: read the logs, say what happened in plain words

**Status:** Proposed (Alex's idea, 2026-12-11; the checks are built, forge-ios#43) · **Updated:** 2026-12-11

**The idea:** when a print fails or something looks wrong, Forge reads the printer's own records and answers directly: "Klipper cancelled this print at 3 h 41 min because the hotend reading dropped 27 °C in one second while the heater was at full power. The thermistor wiring is the likely cause; it glitched 217 times in this log." Then it offers what to do. Prompted by a real case on Alex's Ender (forge log, 2026-12-11), diagnosed by hand from `klippy.log`, `moonraker.log` and the job history.

**Two layers, as everywhere (D-45's tiers)**
1. **Checks, no AI.** Deterministic rules over the printer's data produce *findings* with evidence: who ended the job (a user cancel request vs. `on_error_gcode` vs. a shutdown), Klipper errors in order, heater traces (sudden drops or spikes, oscillation, runaway), MCU timing (`Timer too close`, lost communication, retransmits), host load and under-voltage, restarts during a print, unknown commands, and what each Forge client sent. They work with AI off, give the same answer every time, and are testable against recorded logs.
2. **Explanation, with AI on.** The model gets the findings and the relevant log excerpts (not the whole log) and answers questions: "why did it stop?", "is it safe to start a 10-hour print?", "what changed since last week?". It's an instruction set and tools over the same findings, so it can't invent evidence; every claim links to its log lines. On device by default; a cloud model only by opt-in, with addresses and names stripped first (D-24).

**Where it shows up**
- **After a failed or cancelled print:** a summary card on the job (and in its print record, D-41), with the cause, the evidence and the next step.
- **Before a print:** preflight (D-17) warns when the last job ended badly or a sensor is glitching ("fix the thermistor before a long print").
- **While printing (hub or app in the foreground):** early warnings from the live data Moonraker already streams, so a fault is caught before it ends a print.
- **On request:** "Ask about this printer" from the Printer tab.
- **Fixes go through guidance (D-49):** a finding opens an assistant ("Check the thermistor wiring": power off, reseat the board connector, inspect the cable, re-run PID) or a Help page. Anything that edits config or restarts Klipper follows D-48's consent rules and never runs while printing.

**Shape**
- The checks live in a portable package (a `PrinterKit` module or its own, Foundation only, CI on Linux), so the hub, the Mac and Android can run the same rules; the log formats are Klipper's and Moonraker's, other connectors add their own readers (D-39).
- Reads only: logs over Moonraker's file API (`logs` root), the job history, and the live objects. It never changes the printer.
- A corpus of real, anonymised logs with known causes becomes the test suite and, with consent, grows from users' reports (D-41).

**Open:** which findings ship first (job end cause, heater glitches, MCU timing are the obvious three); whether the free tier gets the checks and the paid AI tier the conversation (D-45, D-38).

**Update (2026-12-11, Alex):** the free core is the checks, a health status, job summaries and a log viewer. AI "deep analysis" of logs is a candidate paid feature, depending on how D-51's providers end up priced; undecided. Building: forge-ios#36.


