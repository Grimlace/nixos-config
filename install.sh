#!/usr/bin/env bash
# Install NixOS for `lace` from the live ISO, in one go:
#
#   curl -fsSLO https://raw.githubusercontent.com/Grimlace/nixos-config/main/install.sh
#   sudo bash install.sh
#
# Wipes the chosen disk, creates EFI + btrfs (@, @home, @nix), clones this repo,
# generates the hardware config, pulls the backup from the private release repo,
# installs, and sets grim's password. Everything destructive asks first.
set -euo pipefail

REPO_URL="https://github.com/Grimlace/nixos-config"
BACKUP_REPO="Grimlace/arch-backup"
HOST="lace"
USER_HOME="/mnt/home/grim"

[ "$(id -u)" = 0 ] || { echo "Run with sudo: sudo bash install.sh" >&2; exit 1; }

if [ -z "${LACE_INSTALL_SHELL:-}" ] && ! curl -fsS --max-time 5 -o /dev/null https://github.com; then
  echo "No internet. Connect first (nmtui), then rerun." >&2; exit 1
fi

# Re-run inside a shell that has every tool we need (the ISO may lack some).
if [ -z "${LACE_INSTALL_SHELL:-}" ]; then
  export LACE_INSTALL_SHELL=1
  exec nix-shell -p git gh unzip parted btrfs-progs dosfstools --run "bash '$(realpath "$0")'"
fi

say()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
ask()  { local a; read -rp "$1 " a </dev/tty; echo "$a"; }

# ---------- keyboard: Latin American, same as the installed system ----------
loadkeys la-latin1 2>/dev/null || true                      # text console
if [ -n "${SUDO_UID:-}" ] && [ -S "/run/user/$SUDO_UID/bus" ]; then  # GNOME live session
  sudo -u "#$SUDO_UID" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$SUDO_UID/bus" \
    gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'latam')]" 2>/dev/null || true
fi

# ---------- 1. disk ----------
say "Disks"
lsblk -d -o NAME,SIZE,MODEL,TYPE | grep -v loop
DISK=$(ask "Disk to install on [/dev/nvme0n1]:"); DISK=${DISK:-/dev/nvme0n1}
[ -b "$DISK" ] || { echo "$DISK is not a block device" >&2; exit 1; }
lsblk "$DISK"
[ "$(ask "Type ERASE to wipe everything on $DISK:")" = "ERASE" ] || { echo "Aborted."; exit 1; }

case "$DISK" in *nvme*|*mmcblk*) P="${DISK}p" ;; *) P="$DISK" ;; esac

say "Partitioning $DISK"
umount -R /mnt 2>/dev/null || true
wipefs -af "$DISK"
parted -s "$DISK" -- mklabel gpt \
  mkpart ESP fat32 1MiB 1GiB set 1 esp on \
  mkpart nixos btrfs 1GiB 100%
udevadm settle
mkfs.fat -F 32 -n EFI "${P}1"
mkfs.btrfs -f -L nixos "${P}2"
udevadm settle

mount "${P}2" /mnt
btrfs subvolume create /mnt/@ /mnt/@home /mnt/@nix
umount /mnt
OPTS=compress=zstd,noatime
mount -o "subvol=@,$OPTS" "${P}2" /mnt
mkdir -p /mnt/home /mnt/nix /mnt/efi
mount -o "subvol=@home,$OPTS" "${P}2" /mnt/home
mount -o "subvol=@nix,$OPTS" "${P}2" /mnt/nix
mount -o umask=0077 "${P}1" /mnt/efi

# ---------- 2. config ----------
say "Cloning $REPO_URL"
mkdir -p "$USER_HOME"
git clone "$REPO_URL" "$USER_HOME/nixos-config"
cd "$USER_HOME/nixos-config"

say "Checking hardware config"
# The committed hardware-configuration.nix was made on this laptop and mounts by label.
# Cross-check its boot-time drivers against what the installer detects, add any missing.
HW="hosts/$HOST/hardware-configuration.nix"
DETECTED=$(nixos-generate-config --root /mnt --show-hardware-config --no-filesystems 2>/dev/null \
  | grep 'boot.initrd.availableKernelModules' | grep -oE '"[A-Za-z0-9_-]+"' || true)
MISSING=""
for m in $DETECTED; do grep -q "$m" "$HW" || MISSING="$MISSING $m"; done
if [ -n "$MISSING" ]; then
  echo "Adding detected boot drivers:$MISSING"
  sed -i "s/\"vmd\" \"nvme\"/\"vmd\" \"nvme\"$MISSING/" "$HW"
else
  echo "Hardware config matches what this machine needs."
fi

VER=$(nixos-version | cut -d. -f1,2)
sed -i "s/system.stateVersion = \"[0-9.]*\";/system.stateVersion = \"$VER\";/" \
  "hosts/$HOST/configuration.nix"
echo "stateVersion set to $VER"

# ---------- 3. backup (optional) ----------
if [ "$(ask "Download the backup from github.com/$BACKUP_REPO? [Y/n]:")" != "n" ]; then
  say "GitHub login (Grimlace): follow the code/URL it prints"
  gh auth login --hostname github.com --git-protocol https --web
  TAG=$(gh release list -R "$BACKUP_REPO" --limit 1 --json tagName -q '.[0].tagName')
  say "Downloading release $TAG"
  DL=$(mktemp -d -p /mnt)
  gh release download "$TAG" -R "$BACKUP_REPO" -D "$DL"
  cat "$DL"/*.zip.part* > "$DL/backup.zip"
  WANT=$(gh release view "$TAG" -R "$BACKUP_REPO" --json body -q .body | grep -oE '[0-9a-f]{64}')
  [ "$(sha256sum "$DL/backup.zip" | cut -d' ' -f1)" = "$WANT" ] \
    || { echo "Backup checksum mismatch, aborting" >&2; exit 1; }
  mkdir -p "$USER_HOME/restore"
  unzip -q "$DL/backup.zip" -d "$USER_HOME/restore"
  rm -rf "$DL"
  echo "Backup unpacked to ~/restore/$TAG"
fi

# ---------- 4. install ----------
say "Installing (this downloads and builds the whole system; takes a while)"
nixos-install --flake "$USER_HOME/nixos-config#$HOST" --no-root-passwd

say "Password for grim"
until nixos-enter --root /mnt -c 'passwd grim' </dev/tty; do echo "Try again."; done

chown -R 1000:100 "$USER_HOME"   # grim = uid 1000, group users

say "Done. Remove the USB, reboot, log in as grim, then run:  ~/nixos-config/restore.sh"
[ "$(ask "Reboot now? [Y/n]:")" = "n" ] || reboot
