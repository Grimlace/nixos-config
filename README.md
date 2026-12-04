# nixos-config

NixOS system + packages; dotfiles (including Doom Emacs) stay in
[my-dotfiles](https://github.com/Grimlace/my-dotfiles) (stow).

## Layout
```
flake.nix            one system per folder in hosts/ (hosts/lace -> .#lace)
modules/common.nix   shared by every machine: user, locale, keyboard, nix, core services
modules/*.nix        shared: desktop (niri + dux), apps, base tools, dev, gaming, appimage
hosts/lace/          this laptop: hardware config (VMD NVMe), NVIDIA PRIME, hostname
```
A new machine gets its own `hosts/<name>/` folder: `install.sh` creates it (hardware
detection + minimal `default.nix`) when you give it a hostname that doesn't exist yet.

---

## 1. Before wiping Arch

1. Pick a passphrase for the secrets archive and **save it in Proton Pass first**.
2. Commit and push any pending changes in this repo.
3. As your user (not sudo):
   ```bash
   cd ~/nixos-config && ./backup.sh --github
   ```
   Asks for sudo, then the passphrase twice. Builds `~/arch-backup-YYYY-MM-DD.zip`, uploads it
   in <2 GB parts as a release of the **private** repo
   [Grimlace/arch-backup](https://github.com/Grimlace/arch-backup), and verifies the upload.
   The data archives are not encrypted, so that repo must stay private (the script refuses otherwise).
4. Optional: also copy the zip to a USB stick.

## 2. Install: one command on the live ISO

Boot the NixOS ISO (minimal or graphical, nothing from it gets installed), connect to
Wi-Fi with `nmtui`, then:
```bash
curl -fsSLO https://raw.githubusercontent.com/Grimlace/nixos-config/main/install.sh
sudo bash install.sh
```
It asks which disk (default `/dev/nvme0n1`), wants you to type `ERASE`, then:
partitions + formats (EFI + btrfs `@`/`@home`/`@nix`), clones this repo, asks the hostname
(Enter = `lace`: uses and cross-checks the committed hardware config; a new name creates a
new host from detected hardware), sets `stateVersion`, logs in to GitHub and downloads + verifies + unzips the
backup into `~/restore`, runs `nixos-install --flake .#<host>`, asks grim's password, reboots.

## 3. First boot: one command

Log in as `grim`, open kitty (`Mod+Return`):
```bash
~/nixos-config/restore.sh
```
GitHub logins (Grimlace, optionally FireSouls25) → verify checksums → secrets (Proton Pass
passphrase, then the git_me/git_uni key passphrases) → data archives → `bootstrap.sh`
(stow dotfiles, Doom, flatpaks). If `~/restore` is missing it downloads the backup itself.

Log out and back in. Still by hand: claude / opencode login, `aws login`, sign in to
sites in Helium. Tailscale reconnects by itself as `lace`. Then `rm -rf ~/restore`.

---

## Manual install (if install.sh fails)

Boot the ISO, connect to Wi-Fi (`nmtui`), open a terminal, `sudo -i`.

**Partition and format.** ⚠ This erases the whole disk. Check the name with `lsblk` first.
```bash
DISK=/dev/nvme0n1
parted $DISK -- mklabel gpt
parted $DISK -- mkpart ESP fat32 1MiB 1GiB
parted $DISK -- set 1 esp on
parted $DISK -- mkpart nixos btrfs 1GiB 100%
mkfs.fat -F 32 -n EFI ${DISK}p1
mkfs.btrfs -f -L nixos ${DISK}p2

mount /dev/disk/by-label/nixos /mnt
btrfs subvolume create /mnt/@ /mnt/@home /mnt/@nix
umount /mnt

OPTS=compress=zstd,noatime
mount -o subvol=@,$OPTS     /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/{home,nix,efi}
mount -o subvol=@home,$OPTS /dev/disk/by-label/nixos /mnt/home
mount -o subvol=@nix,$OPTS  /dev/disk/by-label/nixos /mnt/nix
mount -o umask=0077         /dev/disk/by-label/EFI   /mnt/efi
```

**Get the config from the backup USB.**
```bash
lsblk                                   # find the USB, e.g. /dev/sda1
mkdir -p /usb && mount /dev/sda1 /usb
mkdir -p /mnt/home/grim
nix-shell -p unzip --run 'unzip /usb/arch-backup-*.zip -d /mnt/home/grim/restore'
cp -r /mnt/home/grim/restore/arch-backup-*/nixos-config /mnt/home/grim/nixos-config
cd /mnt/home/grim/nixos-config
```

**State version.** The committed `hosts/lace/hardware-configuration.nix` was made on this
laptop and mounts by label, so keep it (don't regenerate it: it has the `vmd` driver the
NVMe needs).
```bash
nano hosts/lace/default.nix
#   set system.stateVersion to the ISO's version, e.g. "26.11" (see `nixos-version`)
```

**Install.**
```bash
nixos-install --flake .#lace            # asks for a root password at the end
nixos-enter --root /mnt -c 'passwd grim'
chown -R 1000:100 /mnt/home/grim        # grim is uid 1000, group users
reboot
```

---

### Manual first-boot restore

Log in as `grim` in ly, open kitty (`Mod+Return`). The backup is already unpacked in
`~/restore/arch-backup-YYYY-MM-DD/`.

```bash
cd ~/restore/arch-backup-*/ && sha256sum -c SHA256SUMS      # all should say OK

# 1. secrets: SSH keys, rclone/aws config, Wi-Fi (asks the Proton Pass passphrase,
#    then git_me / git_uni passphrases to regenerate their .pub files)
~/nixos-config/restore-secrets.sh secrets.tar.age

# 2. data: Minecraft, SoH, Claude/opencode, Helium, dux state, user services
for f in *.tar.zst; do tar -I zstd -xf "$f" -C ~; done

# 3. GitHub: log in to both accounts
gh auth login        # Grimlace
gh auth login        # FireSouls25
gh auth switch -u Grimlace

# 4. dotfiles (stow), Doom Emacs, flatpaks, user services
~/nixos-config/bootstrap.sh
```

Then log out and back in so niri + dux pick up the stowed config.

Still to do by hand: `claude` / `opencode` login, `aws login`,
re-open Helium and sign in to sites (cookies don't carry over).

When everything works: `rm -rf ~/restore` and keep the zip somewhere safe.

---

## Day to day
- Apply changes: `sudo nixos-rebuild switch --flake ~/nixos-config#lace`
- Update everything: `cd ~/nixos-config && nix flake update` then the rebuild above
- Roll back a bad update: pick an older generation in the boot menu, or
  `sudo nixos-rebuild switch --rollback`
- Per-project tools: a `flake.nix` devShell + `.envrc` with `use flake` (direnv loads it on `cd`)
- AppImages: run them directly (binfmt), Gear Lever for one-offs, `mkAppImage` in
  `modules/appimage.nix` for ones you keep
