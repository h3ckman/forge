# Print server runbook (Raspberry Pi)

_**Path A, Klipper on the V1.1.5** (decided, D-03) · **Path B, OctoPrint on Marlin** (fallback only if flashing fails) · **Path C, forge-hub as a Moonraker agent** (Phase 3). The Pi stores no print projects; they live in iCloud Drive (D-12). Commands are starting points; verify against the upstream docs linked in `research/landscape.md`._

## The printer
Alex's Creality Ender 3 Pro: 235 × 235 × 250 mm. Creality V1.1.5 "silent" board (8-bit ATmega1284P, TMC2208 standalone) running Klipper MCU firmware, with the Marlin `.hex` kept for rollback. Bowden with a metal extruder drive and Capricorn tubing, an all-metal hotend, an upgraded part-cooling fan, a 0.4 mm nozzle (may change), a glass bed and manual leveling. Default material PLA+. It prints D&D minis at 0.12 mm: accuracy and reliability over speed. Keep 16× microstepping, the 8-bit board's step budget.

## Hardware checklist
- Raspberry Pi 5 (4–8 GB) preferred; Pi 4 (4 GB+) fine. Official power supply. A2 microSD or SSD.
- The printer board's USB cable (data-capable).
- **Back-powering:** the Pi's USB 5 V can power the board's logic (LCD lights with the PSU off). Tape the 5 V pin on the USB-A end or use a 5 V-blocking adapter.
- Optional: Pi Camera Module or USB webcam (remote-start glance, failure detection) · ADXL345 accelerometer (input shaping) · ISP programmer (only if the bootloader misbehaves) · smart plug · **smoke detector near the printer**.

## Before touching firmware
1. With Marlin still on the board, connect over USB (Pronterface, or Cura's USB console on the Mac) and save the output of **`M503`**: e-steps (`M92`), PID (`M301`/`M304`), offsets, max feedrates/accelerations.
2. Keep the **Marlin `.hex`** from your last build. Rollback = flash it back with avrdude.

---

## Path A: Klipper + Moonraker + Fluidd (primary)

> **Automated (2026-12-09, D-34):** `infra/pi/README.md` does A1, A2, and A4–A8: `./flash-sd.sh` on the Mac, power the Pi (the first boot installs everything), then `./deploy.sh mcu-flash`. Tailscale (A3) and the phone app (A9) stay manual. The steps below are the reference for what the scripts do.

### A1. Flash the OS
Raspberry Pi Imager → **Raspberry Pi OS Lite (64-bit)**. Settings: hostname `forge-pi`, username, **SSH public key**, timezone America/New_York, Wi-Fi only if Ethernet isn't possible.

### A2. Base setup
```bash
sudo apt update && sudo apt full-upgrade -y
sudo apt install -y git curl unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
# SSH keys only: set PasswordAuthentication no in /etc/ssh/sshd_config, then
sudo systemctl restart ssh
```

### A3. Tailscale
```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --ssh
```
Admin console: enable **MagicDNS** and **HTTPS certificates**. Install Tailscale on the iPhone and Mac. The Pi becomes `forge-pi.<tailnet>.ts.net`; publish HTTPS with `tailscale serve` (check the current CLI syntax).

### A4. Install the Klipper stack
Done by `infra/pi/install.sh` (first boot, or `./deploy.sh` from the Mac): Klipper from git with its own Python environment and service, Moonraker with its own installer, Fluidd behind nginx, Fluidd's macros (`fluidd-config`). Same layout as KIAUH (`~/printer_data`), so KIAUH can add extras later (D-34). Crowsnest comes with a camera.

### A5. Build the MCU firmware
```bash
cd ~/klipper
make menuconfig   # Micro-controller Architecture: Atmega AVR → Processor model: atmega1284p (leave others default)
make
ls -l /dev/serial/by-id/   # V1.1.x boards usually show a CH340 device: usb-1a86_USB2.0-Serial-...
```

### A6. Flash the V1.1.5
This board's Optiboot answers at 115200 (checked after the ISP recovery, 2026-12-09). Klipper's 2018 Ender 3 config mentions 57600 for some Melzi boards; not this one.
```bash
sudo service klipper stop
avrdude -p atmega1284p -c arduino -b 115200 -P /dev/serial/by-id/<your-device> -U out/klipper.elf.hex
sudo service klipper start
```
If it fails, the bootloader is missing or broken: see `RECOVERY-ISP.md` in the Marlin repo (USBasp, already done once).

### A7. `printer.cfg`
- Copy `~/klipper/config/printer-creality-ender3-2018.cfg` → `~/printer_data/config/printer.cfg`.
- `[mcu] serial:` → your `/dev/serial/by-id/...` path.
- Extruder `rotation_distance` = `full_steps_per_rotation × microsteps ÷ steps_per_mm` (e.g., 200 × 16 ÷ your `M92 E` value).
- `[extruder] max_temp` per your all-metal hotend; bed limits; keep microstepping at the board's 16× (8-bit MCU step budget).
- Add `[exclude_object]` (cancel one failed part mid-print) and keep the `[display]` section for the stock LCD.
- `PID_CALIBRATE HEATER=extruder TARGET=210` and `PID_CALIBRATE HEATER=heater_bed TARGET=60` → `SAVE_CONFIG`.
- Klipper's heater verification (`verify_heater`) is active by default; leave it.
- Useful macros now (the app and hub use them later): `PRINT_START`/`PRINT_END` wrappers, `PAUSE`/`RESUME`/`CANCEL_PRINT` (from Fluidd's client macros), a `FORGE_NOTIFY` placeholder.

### A8. `moonraker.conf`
```ini
[octoprint_compat]        # desktop slicers can upload as if this were OctoPrint

[authorization]
trusted_clients:
    192.168.0.0/16        # adjust to your LAN
    100.64.0.0/10         # Tailscale range
cors_domains:
    *.local
    *.ts.net

[history]

[file_manager]
enable_object_processing: True   # exclude-object support for files without labels (verify option name)
```
Create an API key for the app (Moonraker's `fetch-apikey.sh` script, or Fluidd's settings once authentication is enabled).

### A9. Day-one phone app: Mobileraker + Companion
- Install **Mobileraker** (App Store), add `http://forge-pi.local` and the Tailscale name.
- Install **Mobileraker Companion** on the Pi (installer script or Docker image) for push notifications and Live Activities.
- Desktop slicing: OrcaSlicer (physical printer → Klipper/Moonraker) or Cura ("OctoPrint Connection" via `[octoprint_compat]`, or "Moonraker Connection").

### A10. Tune and validate
Pressure advance (tower) → `SET_PRESSURE_ADVANCE` value into the config. Optional input shaping with an ADXL345 wired to the Pi. First layer / Z offset. Print a 0.12 mm mini and compare with a Marlin-era print.

### A11. Backups
- Copy `~/printer_data/config` to the Mac before upgrades.
- Klipper/Moonraker config versioned in the public Forge repo (`~/Development/forge/infra/pi/klipper/`) as **templates**: no API keys, serial-device IDs, LAN ranges, or tailnet names (those go in gitignored local overrides). `./deploy.sh config` syncs them to the Pi.
- Note the Klipper/Moonraker versions in the update's issue when it closes.

---

## Path B: OctoPrint on Marlin (fallback only)
Use this only if Klipper flashing fails or the 8-bit board misbehaves under Klipper.
1. Same A1–A3 base (Pi OS Lite, SSH, Tailscale).
2. Docker (`curl -fsSL https://get.docker.com | sh`), then the official `octoprint/octoprint` image with the printer's `/dev/serial/by-id/...` device mapped (pin a 2.0.x tag). Or flash **OctoPi 1.1.0** (ships OctoPrint 2.0.3).
3. First-run wizard: printer profile 235×235×250, heated bed, baud = your Marlin `BAUDRATE`.
4. Cura → "OctoPrint Connection" (AppKeys); phone → OctoPod.
5. Confirm Marlin thermal runaway protection (`THERMAL_PROTECTION_HOTEND/BED`).
6. Record the fallback in `decisions/README.md` (D-03) and plan an `OctoPrintHost` in the app.

---

## Path C: forge-hub as a Moonraker agent (Phase 3)

### C1. Compose service (`infra/pi/compose.yaml`)
```yaml
services:
  forge-hub:
    image: ghcr.io/<you>/forge-hub:latest   # or build: ../../services/hub
    restart: unless-stopped
    env_file: .env
    network_mode: host        # simplest way to reach Moonraker on localhost:7125
    volumes:
      - /srv/forge/data:/data   # jobs DB, device tokens, job artifacts
    cpus: "1.5"               # leave the Pi's CPU to Klipper
    mem_limit: 1g
```
Projects never live on the Pi, so `/srv/forge` stays small.

### C2. `.env` (never committed)
```dotenv
FORGE_TOKEN_SECRET=change-me
MOONRAKER_URL=ws://127.0.0.1:7125/websocket
MOONRAKER_API_KEY=...
LLM_PROVIDER=anthropic                 # or foundry / azure_openai
ANTHROPIC_API_KEY=...
LLM_MONTHLY_BUDGET_USD=25
APNS_TEAM_ID=...
APNS_KEY_ID=...
APNS_KEY_PATH=/run/secrets/apns.p8
APNS_TOPIC=com.<you>.forge
HEAVY_JOBS_WHILE_PRINTING=defer
```

### C3. Agent behavior
On start: `server.connection.identify` (`client_name: forge-hub`, `type: agent`) → `connection.register_remote_method` (`forge_notify`) → `printer.objects.subscribe` (`print_stats`, `display_status`, `virtual_sdcard`, `extruder`, `heater_bed`). Macro hook example:
```ini
[gcode_macro FORGE_NOTIFY]
gcode:
  {action_call_remote_method("forge_notify", title=params.TITLE|default("Printer"), body=params.BODY|default(""))}
```

### C4. Expose and pair
- LAN `http://forge-pi.local:8787`; remote `tailscale serve` HTTPS.
- `docker compose exec forge-hub forge-hub pair` → QR code / one-time code → scan in the app. Pair the Mac helper the same way if you want its "scan ready" pushes (optional).

### C5. Backups
A copy of `~/printer_data/config` + Klipper config templates (A11), plus a nightly copy of `/srv/forge/data` (jobs, device tokens). Print projects aren't on the Pi.

---

## Troubleshooting
| Symptom | Check |
|---|---|
| Printer not found | Data cable? `ls /dev/serial/by-id/`; another program holding the port (Cura USB printing, a stray OctoPrint) |
| Klipper flash fails | Wrong baud (57600 vs 115200); service still running (`sudo service klipper stop`); no bootloader → Optiboot via ISP |
| "Rescheduled timer in the past" | Step rate too high for the 8-bit MCU: keep 16× microstepping, lower max velocity/acceleration |
| "Timer too close" / MCU shutdowns during prints | Pi CPU contention or undervoltage (`vcgencmd get_throttled`); lower webcam resolution; hub `defer` policy |
| App can't connect remotely | Tailscale up on both ends? Moonraker `trusted_clients`/CORS include the Tailscale range? Using the HTTPS `ts.net` name? |
| Uploads land but don't start | `print=true` sent as a string? File in the `gcodes` root? Klipper in `ready` state? |
