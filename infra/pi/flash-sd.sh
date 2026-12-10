#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# flash-sd.sh: write Raspberry Pi OS Lite (64-bit) to a microSD card from a Mac
# and add cloud-init files, so the Pi boots headless with SSH keys, a hostname
# and (optionally) Wi-Fi. No monitor or keyboard needed.
#
# By default it also copies this folder onto the card, and the first boot runs
# install.sh by itself (Klipper, Moonraker, Fluidd, printer config, firmware
# build; never the firmware flash). Watch it with:
#   ssh pi@forge-pi.local tail -F forge-pi/install.log
#
#   ./flash-sd.sh                 # pick the card from a list
#   ./flash-sd.sh disk4           # name the card yourself
#   ./flash-sd.sh --no-install    # OS + SSH only; run ./deploy.sh yourself later
#
# Settings come from local.env next to this script (see local.env.example).
# It mirrors what Raspberry Pi Imager 2.x writes for "cloudinit-rpi" images:
# user-data, network-config and meta-data on the boot partition, plus
# "ds=nocloud;i=<id>" on cmdline.txt.
#
# Runs with macOS's bash 3.2. Needs sudo once, for writing the raw disk.

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"

# Pinned image. To move to a newer release, change these three lines; the
# checksum comes from the .sha256 file next to the image on downloads.raspberrypi.com.
IMAGE_URL="https://downloads.raspberrypi.com/raspios_lite_arm64/images/raspios_lite_arm64-2026-12-09/2026-12-09-raspios-trixie-arm64-lite.img.xz"
IMAGE_SHA256="9ef57500574c86ea001b4eb9ccadd04757de7dccf6ab752621c254c54a396e87"
IMAGE_NAME="$(basename "$IMAGE_URL")"

# Defaults; local.env overrides them.
PI_HOSTNAME="forge-pi"
PI_USER="pi"
PI_TIMEZONE="America/New_York"
PI_KEYMAP="us"
SSH_PUBKEY_FILE="$HOME/.ssh/id_ed25519.pub"
WIFI_SSID=""
WIFI_PASSWORD=""
WIFI_COUNTRY="US"
CACHE_DIR="$HOME/Library/Caches/forge-pi"

if [ -f "$HERE/local.env" ]; then
  # shellcheck disable=SC1091
  . "$HERE/local.env"
fi

die() { echo "error: $*" >&2; exit 1; }
say() { printf '\n==> %s\n' "$*"; }

[ "$(uname -s)" = "Darwin" ] || die "this script is for macOS"
[ -f "$SSH_PUBKEY_FILE" ] || die "no SSH public key at $SSH_PUBKEY_FILE (make one with: ssh-keygen -t ed25519)"
SSH_PUBKEY="$(head -n 1 "$SSH_PUBKEY_FILE")"
command -v xz >/dev/null || die "xz is missing: brew install xz"

# ---------------------------------------------------------------- image
mkdir -p "$CACHE_DIR"
IMAGE_PATH="$CACHE_DIR/$IMAGE_NAME"
if [ ! -f "$IMAGE_PATH" ]; then
  say "Downloading $IMAGE_NAME (about 540 MB)"
  curl -fL --progress-bar -o "$IMAGE_PATH.part" "$IMAGE_URL"
  mv "$IMAGE_PATH.part" "$IMAGE_PATH"
fi
say "Checking the image checksum"
actual="$(shasum -a 256 "$IMAGE_PATH" | awk '{print $1}')"
if [ "$actual" != "$IMAGE_SHA256" ]; then
  rm -f "$IMAGE_PATH"
  die "checksum mismatch (got $actual). Deleted the download; run again."
fi
echo "ok"

# ---------------------------------------------------------------- card
DISK=""
AUTO_INSTALL=1
for arg in "$@"; do
  case "$arg" in
    --no-install) AUTO_INSTALL=0 ;;
    -*) die "unknown option $arg" ;;
    *) DISK="$arg" ;;
  esac
done
if [ -z "$DISK" ]; then
  say "Disks (the card is the one about the size of your microSD; internal disks are refused)"
  diskutil list physical || true
  printf '\nWhich disk is the microSD card? (for example disk4): '
  read -r DISK
fi
DISK="${DISK#/dev/}"
case "$DISK" in
  disk[0-9]|disk[0-9][0-9]) ;;
  *) die "expected a whole disk like disk4, got '$DISK'" ;;
esac

info="$(diskutil info "/dev/$DISK")" || die "no such disk: $DISK"
echo "$info" | grep -Eq 'Device Location: +External|Removable Media: +(Removable|Yes)' \
  || die "/dev/$DISK is not external/removable. Refusing."
size="$(echo "$info" | awk -F': +' '/Disk Size/ {print $2; exit}')"
media="$(echo "$info" | awk -F': +' '/Media Name/ {print $2; exit}')"

say "About to ERASE /dev/$DISK: $media, $size"
printf 'Type the disk name (%s) to continue: ' "$DISK"
read -r confirm
[ "$confirm" = "$DISK" ] || die "not confirmed"

say "Writing the image (sudo asks for your Mac password; takes a few minutes)"
diskutil unmountDisk "/dev/$DISK"
xz -dc "$IMAGE_PATH" | sudo dd of="/dev/r$DISK" bs=4m status=progress
sync

# ---------------------------------------------------------------- cloud-init
say "Mounting the boot partition"
diskutil mountDisk "/dev/$DISK" >/dev/null || true
BOOT=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if [ -f /Volumes/bootfs/cmdline.txt ]; then BOOT=/Volumes/bootfs; break; fi
  sleep 1
done
[ -n "$BOOT" ] || die "boot partition did not mount at /Volumes/bootfs"

yaml_quote() {
  # Double-quoted YAML scalar: escape backslash and double quote.
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '"%s"' "$s"
}

INSTANCE_ID="forge-pi-$(date +%s)"

cat > "$BOOT/user-data" <<EOF
#cloud-config
manage_resolv_conf: false

hostname: $(yaml_quote "$PI_HOSTNAME")
manage_etc_hosts: localhost
timezone: $(yaml_quote "$PI_TIMEZONE")
keyboard:
  model: pc105
  layout: $(yaml_quote "$PI_KEYMAP")

user:
  name: $(yaml_quote "$PI_USER")
  shell: /bin/bash
  lock_passwd: true
  ssh_authorized_keys:
    - $(yaml_quote "$SSH_PUBKEY")
  sudo: ALL=(ALL) NOPASSWD:ALL

ssh_pwauth: false

runcmd:
  - [ systemctl, enable, --now, ssh ]
EOF

if [ "$AUTO_INSTALL" = 1 ]; then
  # Copy this folder to the boot partition; first boot moves it to ~/forge-pi
  # and runs install.sh as the user. The copy on the card is removed on success.
  mkdir -p "$BOOT/forge-pi"
  COPYFILE_DISABLE=1 tar -C "$HERE" --no-xattrs --no-mac-metadata \
      --exclude ./.claude --exclude './*.img' --exclude './*.img.xz' -cf - . \
    | tar -C "$BOOT/forge-pi" -xf -
  home="/home/$PI_USER"
  cat >> "$BOOT/user-data" <<EOF
  - [ sh, -c, "cp -r /boot/firmware/forge-pi $home/forge-pi && chown -R $PI_USER:$PI_USER $home/forge-pi && su - $PI_USER -c 'bash ~/forge-pi/install.sh > ~/forge-pi/install.log 2>&1' && rm -rf /boot/firmware/forge-pi" ]
EOF
fi

if [ -n "$WIFI_SSID" ]; then
  {
    echo "network:"
    echo "  version: 2"
    echo "  ethernets:"
    echo "    eth0:"
    echo "      dhcp4: true"
    echo "      dhcp6: true"
    echo "      optional: true"
    echo "  wifis:"
    echo "    wlan0:"
    echo "      dhcp4: true"
    echo "      regulatory-domain: $(yaml_quote "$WIFI_COUNTRY")"
    echo "      access-points:"
    echo "        $(yaml_quote "$WIFI_SSID"):"
    echo "          password: $(yaml_quote "$WIFI_PASSWORD")"
    echo "      optional: true"
  } > "$BOOT/network-config"
else
  rm -f "$BOOT/network-config"
fi

printf 'instance-id: %s\n' "$INSTANCE_ID" > "$BOOT/meta-data"

cmdline="$(tr -d '\n' < "$BOOT/cmdline.txt")"
case "$cmdline" in
  *"ds=nocloud"*) ;;
  *) cmdline="$cmdline ds=nocloud;i=$INSTANCE_ID" ;;
esac
if [ -n "$WIFI_SSID" ]; then
  case "$cmdline" in
    *"ieee80211_regdom"*) ;;
    *) cmdline="$cmdline cfg80211.ieee80211_regdom=$WIFI_COUNTRY" ;;
  esac
fi
printf '%s\n' "$cmdline" > "$BOOT/cmdline.txt"

sync
diskutil eject "/dev/$DISK" >/dev/null

say "Done. Card ejected."
cat <<EOF

Next:
  1. Plug the printer's USB cable into the Pi and turn the printer on (optional
     now; without it the config uses /dev/ttyUSB0 until ./deploy.sh config).
     Never while the printer is printing: connecting resets its board.
  2. Put the card in the Pi 5, plug in Ethernet (if used), then power.
  3. About 3 minutes later SSH works: ssh $PI_USER@$PI_HOSTNAME.local
EOF
if [ "$AUTO_INSTALL" = 1 ]; then
  cat <<EOF
  4. The install runs by itself for about 20 minutes. Follow it with:
       ssh $PI_USER@$PI_HOSTNAME.local tail -F forge-pi/install.log
     Then open http://$PI_HOSTNAME.local and run ./deploy.sh mcu-flash.
EOF
else
  echo "  4. Run ./deploy.sh to install everything."
fi
if [ -n "$WIFI_SSID" ]; then
  echo "  Wi-Fi: $WIFI_SSID (also on Ethernet if plugged in)"
fi
