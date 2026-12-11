# forge-pi: from a blank SD card to Klipper on the Ender 3 Pro

Headless, from the Mac: flash the card, power the Pi, flash the printer board.
Stock Raspberry Pi OS Lite plus our scripts; no image to maintain, no Ansible,
no KIAUH dependency (D-34). The install uses the same folder layout and service
names as KIAUH, so KIAUH can still be used later for extras.

| File | Runs on | Does |
| --- | --- | --- |
| `flash-sd.sh` | Mac | Downloads Pi OS Lite 64-bit (Trixie, 2026-12-09), checks the SHA-256, writes the card, adds cloud-init: hostname, user, your SSH key, Wi-Fi if set. Copies this folder onto the card so the first boot runs `install.sh` by itself (`--no-install` to skip). |
| `deploy.sh` | Mac | Copies this folder to the Pi and runs `install.sh` over SSH. Arguments pass through. |
| `install.sh` | Pi | Updates, Klipper, Moonraker, Fluidd + nginx, printer config, builds the board firmware. Safe to run again. |
| `klipper/printer.cfg` | | Ender 3 Pro config: Klipper's 2018 Ender 3 pins plus the values from the Marlin build. |
| `klipper/moonraker.conf` | | API settings: trusts only the LAN subnet, OctoPrint-compatible uploads, optional LAN announcement (`[zeroconf]`, on unless `MOONRAKER_ZEROCONF="no"`), update manager. |
| `klipper/mcu-atmega1284p.config` | | Firmware build settings for the V1.1.5 board. |
| `nginx/fluidd.conf` | | Fluidd on port 80 with Moonraker on the same address. |
| `local.env.example` | | Your settings (Wi-Fi, overrides). Copy to `local.env`; it is gitignored. |

## Use as much or as little as you want (D-36)

- **All of it:** `flash-sd.sh`, then the first boot installs everything (below).
- **Just the OS:** `./flash-sd.sh --no-install` gives a plain Pi OS Lite with your SSH key; install the rest however you like (by hand following `docs/guides/print-server.md`, KIAUH, or `./deploy.sh` later).
- **One piece:** `./deploy.sh klipper` (or `moonraker`, `fluidd`, `config`, `mcu-build`, `mcu-flash`); each step checks what's already there.
- **Not our setup at all:** the Forge apps work with any Klipper + Moonraker, however it was installed (MainsailOS, KIAUH, by hand).

## What you need

- Raspberry Pi 5 (8 GB) with the **official 27 W USB-C power supply** and the **Active Cooler**.
- A microSD card (128 GB A2 is fine) and a card reader for the Mac.
- An **Ethernet cable** to the router (recommended), or Wi-Fi details in `local.env`.
- The printer's USB cable: **USB-A (Pi) to mini-USB (V1.1.5 board)**. It must carry data.
- Optional: something to stop the Pi powering the board over USB (see below).

On the Mac: Homebrew's `xz` (already installed) and the SSH key `~/.ssh/id_ed25519.pub` (already there).

## 1. Flash the card (Mac, about 5 minutes)

```bash
cd ~/Development/forge/infra/pi
cp local.env.example local.env   # optional: only needed for Wi-Fi or other changes
./flash-sd.sh
```

It lists external disks, asks which one is the card, makes you type its name
to confirm, then asks for your Mac password once (for `sudo dd`). It refuses
internal disks. The card is ejected when done.

## 2. First boot installs everything (about 20 minutes, hands off)

Printer USB cable into the Pi and printer on (so the board is found), card in
the Pi, Ethernet in, power in. No monitor or keyboard needed.

> **Never connect the Pi to the printer while it's printing from its SD card.**
> Klipper on the Pi opens the USB port as soon as it appears, and opening it
> resets the board (Arduino-style auto-reset), which ends the print. Wait until
> the print is done. If the printer wasn't connected during the install, that's
> fine: connect it later and run `./deploy.sh config`.

After about 3 minutes SSH works; follow the install from the Mac:

```bash
ssh pi@forge-pi.local tail -F forge-pi/install.log
```

If the name doesn't resolve yet, wait a minute; or find the Pi's address in the router's client list and use `ssh pi@<address>`.
Login is by key only; there is no password. `sudo` works without one.

The first boot runs `install.sh` (`base klipper moonraker fluidd config mcu-build status`).
When the log ends with the status block, `http://forge-pi.local` shows Fluidd.
Klipper reports that it can't talk to the board, because the board still runs Marlin. That's expected.

## 3. Or install over SSH (if you used `--no-install`, or to re-run)

```bash
./deploy.sh
```

Same steps, with the output in your terminal. Running it again is safe; it's also how changes in this folder reach the Pi.

## 4. Flash Klipper to the printer board (1 minute)

```bash
./deploy.sh mcu-flash
```

It shows the device and the firmware file and asks `Flash the printer board now? [y/N]`.
It uses the board's USB bootloader at 115200 (repaired over ISP on 2026-12-09),
so no programmer is needed. The printer's LCD goes blank during the flash and comes
back with Klipper's screen.

**Going back to Marlin:** the bootloader stays, so on the Pi:

```bash
sudo systemctl stop klipper
sudo avrdude -p atmega1284p -c arduino -b 115200 -P /dev/serial/by-id/usb-1a86* -D -U flash:w:ender3pro-v115-marlin2.1.3.hex:i
```

(copy `firmware/ender3pro-v115-marlin2.1.3.hex` from the Marlin repo to the Pi first).

## 5. First checks in Fluidd (about 30 minutes)

Open `http://forge-pi.local`, then in the console:

1. `STATUS`: Klipper should be Ready.
2. Heaters read room temperature; the Pi's temperature shows as `raspberry_pi`.
3. `G28`: homes X, Y, Z. Keep a hand near the power switch the first time.
4. `PID_CALIBRATE HEATER=extruder TARGET=210`, then `SAVE_CONFIG` (Klipper restarts).
5. `PID_CALIBRATE HEATER=heater_bed TARGET=60`, then `SAVE_CONFIG`.
6. `BED_SCREWS_ADJUST`: paper test at each screw, like the Marlin tramming menu.
7. Extruder check: heat to 200, mark the filament 120 mm above the extruder, `M83` then `G1 E100 F100`. 20 mm left means `rotation_distance` (32.854) is right.
8. Slice a small part in Cura, upload it through Fluidd, and print it.

## Day to day

- `./deploy.sh status`: services, board connection, Klipper state.
- Change `klipper/moonraker.conf` here, then `./deploy.sh config`.
- `printer.cfg` on the Pi belongs to you after the first install (SAVE_CONFIG writes to it).
  Template changes arrive as `printer.cfg.forge-template` next to it; merge by hand.
- Updates for Klipper, Moonraker and Fluidd: Fluidd → Settings → Software Updates. Don't update during a print.
- OS security updates install themselves (unattended-upgrades).

## Cura

Cura's start/end G-code is Marlin-style, which Klipper accepts (M104/M109/M140/M190/G28/G92).
Send files with Cura's "OctoPrint Connection" plugin pointed at `http://forge-pi.local`
(Moonraker's `[octoprint_compat]`), or save the G-code and upload it in Fluidd.
Unknown Marlin-only commands are reported in the console and skipped.

## Back-powering

The Pi's USB port supplies 5 V to the board, so the LCD can glow with the
printer switched off and the board may half-run. It's harmless for setup. To
stop it, put a thin strip of tape over the 5 V contact (pin 1, VBUS) of the USB-A
plug, checking a pinout first, or use a USB 5 V blocker.

## Why not KIAUH

KIAUH is the community's menu-driven installer (and, since July 2026, also
scriptable). It adds menus, several printers on one Pi, removal, backups and
extras (KlipperScreen, Crowsnest). For one printer with fixed parts it would add
a second program and its own update prompts between us and upstream, while the
install itself is about 100 lines here plus Moonraker's own installer. Updates
come from Moonraker's update manager either way. Because the layout matches
(`~/printer_data`, `klipper.service`, `moonraker.service`), running KIAUH later
for an extra should find this install; check that on the first real Pi.

## Not in this first version

Tailscale (remote access), camera (Crowsnest), Mobileraker Companion, Spoolman,
input shaping. Each is an extra step in `install.sh` or a small Docker Compose
file when it's needed. Building a ready-made "forge-pi" image with
`rpi-image-gen` comes after these scripts settle.
