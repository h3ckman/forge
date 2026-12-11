#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# install.sh: turn a fresh Raspberry Pi OS Lite (64-bit, Trixie) into the
# printer server: Klipper + Moonraker + Fluidd, configured for the Ender 3 Pro
# on the Creality V1.1.5 board. Runs ON THE PI as the normal user (not root).
# deploy.sh on the Mac copies this folder to ~/forge-pi and runs it over SSH.
#
#   ./install.sh                 # base klipper moonraker fluidd config mcu-build
#   ./install.sh config          # one step (or several, in any order)
#   ./install.sh mcu-flash       # flash Klipper to the printer board (asks first)
#   ./install.sh status
#
# Safe to run again: each step checks what is already there. Upstream code is
# cloned once; after that Fluidd's "Software updates" panel (Moonraker's
# update manager) keeps Klipper, Moonraker and Fluidd current.

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DATA="$HOME/printer_data"
CFG="$DATA/config"
KLIPPER_HEX="$HOME/klipper/out/klipper.elf.hex"

TRUSTED_CLIENTS=""
MCU_SERIAL=""
if [ -f "$HERE/local.env" ]; then
  chmod 600 "$HERE/local.env"
  # shellcheck disable=SC1091
  . "$HERE/local.env"
fi

say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "run as your normal user, not root (it uses sudo where needed)"

apt_install() {
  sudo DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 install -y --no-install-recommends "$@"
}

# Write stdin to a root-owned file only if the content changed.
sudo_write() {
  local dest="$1" tmp
  tmp="$(mktemp)"
  cat > "$tmp"
  if ! sudo cmp -s "$tmp" "$dest" 2>/dev/null; then
    sudo install -m 644 "$tmp" "$dest"
    echo "wrote $dest"
  fi
  rm -f "$tmp"
}

# ---------------------------------------------------------------- base
step_base() {
  # A Pi has no battery-backed clock; apt rejects its lists until the time syncs.
  local i
  for i in $(seq 60); do
    [ "$(timedatectl show -p NTPSynchronized --value 2>/dev/null)" = "yes" ] && break
    [ "$i" = 1 ] && echo "waiting for the clock to sync..."
    sleep 2
  done

  say "System update and base packages"
  # On first boot the system's own apt timers may hold the lock; wait instead of failing.
  sudo apt-get -o DPkg::Lock::Timeout=600 update
  sudo DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 -y \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade
  apt_install git curl unzip nginx \
    python3-venv python3-dev python3-virtualenv virtualenv libffi-dev build-essential \
    libncurses-dev libusb-1.0-0 pkg-config \
    avrdude gcc-avr binutils-avr avr-libc \
    unattended-upgrades

  say "Automatic security updates"
  printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' \
    | sudo_write /etc/apt/apt.conf.d/20auto-upgrades

  say "SSH: keys only"
  printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin no\n' \
    | sudo_write /etc/ssh/sshd_config.d/10-forge.conf
  sudo systemctl reload-or-restart ssh

  say "Fewer SD card writes: cap the system journal at 100 MB"
  sudo mkdir -p /etc/systemd/journald.conf.d
  printf '[Journal]\nSystemMaxUse=100M\n' | sudo_write /etc/systemd/journald.conf.d/10-forge.conf
  sudo systemctl restart systemd-journald

  # Serial access to the printer board.
  sudo usermod -aG dialout,tty "$USER"
}

# ---------------------------------------------------------------- klipper
step_klipper() {
  say "Klipper (host side)"
  [ -d "$HOME/klipper/.git" ] || git clone https://github.com/Klipper3d/klipper.git "$HOME/klipper"
  [ -x "$HOME/klippy-env/bin/python" ] || python3 -m venv "$HOME/klippy-env"
  "$HOME/klippy-env/bin/pip" install -q -r "$HOME/klipper/scripts/klippy-requirements.txt"

  mkdir -p "$DATA/config" "$DATA/logs" "$DATA/gcodes" "$DATA/systemd" "$DATA/comms"
  cat > "$DATA/systemd/klipper.env" <<EOF
KLIPPER_ARGS="$HOME/klipper/klippy/klippy.py $CFG/printer.cfg -I $DATA/comms/klippy.serial -l $DATA/logs/klippy.log -a $DATA/comms/klippy.sock"
EOF

  sudo_write /etc/systemd/system/klipper.service <<EOF
[Unit]
Description=Klipper 3D printer firmware (host)
Documentation=https://www.klipper3d.org/
After=network-online.target
Wants=udev.target

[Install]
WantedBy=multi-user.target

[Service]
Type=simple
User=$USER
RemainAfterExit=yes
WorkingDirectory=$HOME/klipper
EnvironmentFile=$DATA/systemd/klipper.env
ExecStart=$HOME/klippy-env/bin/python \$KLIPPER_ARGS
Restart=always
RestartSec=10
EOF
  sudo systemctl daemon-reload
  sudo systemctl enable klipper
}

# ---------------------------------------------------------------- moonraker
detect_lan() {
  # IPv4 subnets the Pi is on, plus its IPv6 on-link prefixes: browsers often
  # reach forge-pi.local over IPv6, and Moonraker would then ask for a login.
  {
    ip -o -4 route list scope link proto kernel 2>/dev/null
    ip -o -6 route list 2>/dev/null | grep -E ' proto (kernel|ra) ' | grep -v -E '^(default|fe80::/64|multicast)'
  } | grep -v -E ' dev (docker|br-|veth|tailscale)' \
    | awk '{print $1}' | sort -u
  echo "fe80::/10"
}

render_moonraker_conf() {
  local trusted lines="" c tmp dest="$CFG/moonraker.conf"
  trusted="${TRUSTED_CLIENTS:-$(detect_lan)}"
  [ -n "$trusted" ] || warn "no LAN subnet found; only this Pi is trusted. Set TRUSTED_CLIENTS in local.env."
  for c in $trusted; do lines="${lines}    ${c}\n"; done
  mkdir -p "$CFG"
  tmp="$(mktemp)"
  local zc="[zeroconf]"
  [ "${MOONRAKER_ZEROCONF:-yes}" = "no" ] && zc="# [zeroconf] off (MOONRAKER_ZEROCONF=no)"
  awk -v repl="$lines" -v zc="$zc" '$0 == "@TRUSTED_CLIENTS@" { printf "%s", repl; next }
    $0 == "@ZEROCONF@" { print zc; next } { print }' \
    "$HERE/klipper/moonraker.conf" > "$tmp"
  if [ -f "$dest" ] && ! cmp -s "$tmp" "$dest"; then
    cp "$dest" "$dest.bak"
    echo "moonraker.conf changed; previous copy kept as moonraker.conf.bak"
  fi
  mv "$tmp" "$dest"
  echo "trusted clients: $(echo $trusted)"
}

step_moonraker() {
  say "Moonraker"
  [ -d "$HOME/moonraker/.git" ] || git clone https://github.com/Arksine/moonraker.git "$HOME/moonraker"
  # Write our config first, so Moonraker's installer keeps it.
  render_moonraker_conf
  "$HOME/moonraker/scripts/install-moonraker.sh"
}

# ---------------------------------------------------------------- fluidd
step_fluidd() {
  say "Fluidd (web UI) behind nginx"
  if [ ! -f "$HOME/fluidd/index.html" ]; then
    local zip
    zip="$(mktemp)"
    curl -fsSL -o "$zip" https://github.com/fluidd-core/fluidd/releases/latest/download/fluidd.zip
    mkdir -p "$HOME/fluidd"
    unzip -q -o "$zip" -d "$HOME/fluidd"
    rm -f "$zip"
  fi
  [ -d "$HOME/fluidd-config/.git" ] || git clone https://github.com/fluidd-core/fluidd-config.git "$HOME/fluidd-config"
  mkdir -p "$CFG"
  ln -sf "$HOME/fluidd-config/fluidd.cfg" "$CFG/fluidd.cfg"

  # nginx runs as www-data and must be able to walk into ~/fluidd.
  chmod o+x "$HOME"

  printf 'map $http_upgrade $connection_upgrade {\n  default upgrade;\n  '"''"' close;\n}\n' \
    | sudo_write /etc/nginx/conf.d/upgrade.conf
  sed "s|@HOME@|$HOME|g" "$HERE/nginx/fluidd.conf" | sudo_write /etc/nginx/sites-available/fluidd
  sudo ln -sf /etc/nginx/sites-available/fluidd /etc/nginx/sites-enabled/fluidd
  sudo rm -f /etc/nginx/sites-enabled/default
  sudo nginx -t
  sudo systemctl enable nginx
  sudo systemctl reload-or-restart nginx
}

# ---------------------------------------------------------------- config
detect_serial() {
  if [ -n "$MCU_SERIAL" ]; then echo "$MCU_SERIAL"; return; fi
  local devs=() d
  for d in /dev/serial/by-id/*; do [ -e "$d" ] && devs+=("$d"); done
  if [ "${#devs[@]}" -eq 1 ]; then
    echo "${devs[0]}"
  elif [ "${#devs[@]}" -eq 0 ]; then
    warn "printer not found on USB; using /dev/ttyUSB0. Plug it in and run: ./install.sh config"
    echo /dev/ttyUSB0
  else
    for d in "${devs[@]}"; do
      case "$d" in *1a86*) echo "$d"; return ;; esac
    done
    warn "several serial devices; using ${devs[0]}. Set MCU_SERIAL in local.env to choose."
    echo "${devs[0]}"
  fi
}

step_config() {
  say "Printer config"
  mkdir -p "$CFG" "$DATA/gcodes"
  local serial
  serial="$(detect_serial)"
  printf '# Written by install.sh on each run. Set MCU_SERIAL in local.env to override.\n[mcu]\nserial: %s\n' \
    "$serial" > "$CFG/forge-mcu.cfg"
  echo "printer serial: $serial"

  if [ ! -f "$CFG/printer.cfg" ]; then
    cp "$HERE/klipper/printer.cfg" "$CFG/printer.cfg"
    echo "created printer.cfg"
  else
    cp "$HERE/klipper/printer.cfg" "$CFG/printer.cfg.forge-template"
    echo "printer.cfg exists (it is yours now); latest template saved as printer.cfg.forge-template"
  fi

  render_moonraker_conf

  [ ! -f /etc/systemd/system/klipper.service ] || sudo systemctl restart klipper
  [ ! -f /etc/systemd/system/moonraker.service ] || sudo systemctl restart moonraker
}

# ---------------------------------------------------------------- printer board firmware
step_mcu_build() {
  say "Build Klipper firmware for the ATmega1284P"
  cp "$HERE/klipper/mcu-atmega1284p.config" "$HOME/klipper/.config"
  make -C "$HOME/klipper" olddefconfig >/dev/null
  grep -q '^CONFIG_MCU="atmega1284p"' "$HOME/klipper/.config" || die "menuconfig did not select atmega1284p"
  grep -q '^CONFIG_CLOCK_FREQ=16000000' "$HOME/klipper/.config" || die "clock is not 16 MHz"
  make -C "$HOME/klipper" clean >/dev/null
  make -C "$HOME/klipper" -j"$(nproc)"
  ls -l "$KLIPPER_HEX"
}

step_mcu_flash() {
  local dev answer
  dev="$(detect_serial)"
  [ -e "$dev" ] || die "printer board not found at $dev. Is the USB cable in and the printer on?"
  [ -f "$KLIPPER_HEX" ] || step_mcu_build

  say "Flash Klipper to the printer board"
  echo "Device:  $dev"
  echo "File:    $KLIPPER_HEX"
  echo "This replaces Marlin on the board. The USB bootloader stays, so Marlin can go back the same way."
  if [ "${FORGE_YES:-}" != "1" ]; then
    read -r -p "Flash the printer board now? [y/N] " answer
    case "$answer" in y|Y|yes|YES) ;; *) die "not flashed" ;; esac
  fi
  sudo systemctl stop klipper || true
  # The board's Optiboot listens at 115200 (checked 2026-12-09 after the ISP recovery).
  sudo avrdude -p atmega1284p -c arduino -b 115200 -P "$dev" -D -U "flash:w:$KLIPPER_HEX:i"
  sudo systemctl start klipper
  echo "Flashed. Open http://$(hostname).local and check that Klipper says Ready."
}

# ---------------------------------------------------------------- status
step_status() {
  say "Status"
  local s devs
  for s in klipper moonraker nginx; do
    printf '%-10s %s\n' "$s" "$(systemctl is-active "$s" 2>/dev/null || true)"
  done
  devs="$(ls /dev/serial/by-id/ 2>/dev/null | tr '\n' ' ' || true)"
  printf 'serial     %s\n' "${devs:-none: printer off, unplugged, or a charge-only cable}"
  printf 'mcu.cfg    %s\n' "$(grep -m1 '^serial:' "$CFG/forge-mcu.cfg" 2>/dev/null || echo missing)"
  python3 - <<'PY'
import json, urllib.request
def get(path):
    try:
        with urllib.request.urlopen("http://127.0.0.1:7125" + path, timeout=5) as r:
            return json.load(r).get("result", {})
    except Exception as e:
        return {"_error": str(e)}
s = get("/server/info")
if "_error" in s:
    print("moonraker  not answering (" + s["_error"] + "); it can take a minute after a restart")
else:
    print("klippy    ", s.get("klippy_state", "?"), "" if s.get("klippy_connected") else "(Klipper not connected to Moonraker)")
    p = get("/printer/info")
    msg = (p.get("state_message") or "").strip().splitlines()
    if msg:
        print("message   ", msg[0])
PY
  printf 'web UI     http://%s.local  (or http://%s)\n' "$(hostname)" "$(hostname -I | awk '{print $1}')"
}

# ---------------------------------------------------------------- main
# The Pi's own name must be in /etc/hosts, or sudo warns "unable to resolve host".
fix_hosts() {
  local h
  h="$(hostname)"
  if ! grep -qE "^127\.0\.1\.1[[:space:]]+${h}([[:space:]]|\$)" /etc/hosts; then
    sudo sed -i '/^127\.0\.1\.1[[:space:]]/d' /etc/hosts 2>/dev/null
    echo "127.0.1.1 $h" | sudo tee -a /etc/hosts >/dev/null
    echo "added $h to /etc/hosts"
  fi
}
fix_hosts

if [ "$#" -eq 0 ]; then
  set -- base klipper moonraker fluidd config mcu-build status
fi
for step in "$@"; do
  case "$step" in
    base)       step_base ;;
    klipper)    step_klipper ;;
    moonraker)  step_moonraker ;;
    fluidd)     step_fluidd ;;
    config)     step_config ;;
    mcu-build)  step_mcu_build ;;
    mcu-flash)  step_mcu_flash ;;
    status)     step_status ;;
    *) die "unknown step '$step' (base klipper moonraker fluidd config mcu-build mcu-flash status)" ;;
  esac
done

if [ "$*" = "base klipper moonraker fluidd config mcu-build status" ]; then
  cat <<EOF

Next: flash Klipper to the printer board (printer on, USB cable in):
  ./deploy.sh mcu-flash        (from the Mac)
  ~/forge-pi/install.sh mcu-flash   (on the Pi)
EOF
fi
