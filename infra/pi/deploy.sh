#!/bin/bash
# SPDX-License-Identifier: MPL-2.0
# deploy.sh: from the Mac, copy this folder to the Pi (~/forge-pi) and run
# install.sh there over SSH. Arguments pass through to install.sh.
#
#   ./deploy.sh                # full install (about 15 minutes the first time)
#   ./deploy.sh config         # push config changes only
#   ./deploy.sh mcu-flash      # flash Klipper to the printer board (asks first)
#   ./deploy.sh status
#
# Target: PI_HOST, or PI_USER@PI_HOSTNAME.local (local.env), or pi@forge-pi.local.

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
PI_USER="pi"
PI_HOSTNAME="forge-pi"
PI_HOST=""
if [ -f "$HERE/local.env" ]; then
  # shellcheck disable=SC1091
  . "$HERE/local.env"
fi
TARGET="${PI_HOST:-$PI_USER@$PI_HOSTNAME.local}"

SSH_OPTS="-o StrictHostKeyChecking=accept-new -o ConnectTimeout=10"

echo "==> Copying infra/pi to $TARGET:~/forge-pi"
# shellcheck disable=SC2086
COPYFILE_DISABLE=1 tar -C "$HERE" --no-xattrs --no-mac-metadata \
    --exclude ./.claude --exclude './*.img' --exclude './*.img.xz' -cf - . \
  | ssh $SSH_OPTS "$TARGET" 'mkdir -p ~/forge-pi && tar -C ~/forge-pi --warning=no-unknown-keyword -xf -'

args=""
for a in "$@"; do args="$args $(printf '%q' "$a")"; done
echo "==> Running install.sh$args on the Pi"
# shellcheck disable=SC2086
exec ssh -t $SSH_OPTS "$TARGET" "bash ~/forge-pi/install.sh$args"
