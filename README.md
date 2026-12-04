# nixos-config

NixOS for `lace` (Intel TigerLake + GTX 1650 Mobile). System + packages live here;
dotfiles stay in [my-dotfiles](https://github.com/Grimlace/my-dotfiles) (stow),
Doom config in [doom-config](https://github.com/Grimlace/doom-config).

---

## 1. Before wiping Arch

1. Pick a passphrase for the secrets archive and **save it in Proton Pass first**.
2. Commit and push any pending changes in this repo.
3. Run, as your user (not with sudo):
   ```bash
   cd ~/nixos-config && ./backup.sh
   ```
   It asks for your sudo password, then the passphrase twice, and produces
   **`~/arch-backup-YYYY-MM-DD.zip`**. That zip contains the secrets, the data archives
   **and a copy of this repo**, so the install needs nothing else.
4. Copy the zip to a USB stick (not the one you flash the ISO onto) and check it opens.

---

## 2. Install (from the NixOS live ISO)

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

**Hardware config + state version.**
```bash
nixos-generate-config --root /mnt --show-hardware-config > hosts/lace/hardware-configuration.nix
nano hosts/lace/configuration.nix
#   set system.stateVersion to the ISO's version, e.g. "26.11" (see `nixos-version`)
```
(The generated file won't have `compress=zstd` on the mounts. Optionally add
`"compress=zstd" "noatime"` to each btrfs `options` list in it.)

**Install.**
```bash
nixos-install --flake .#lace            # asks for a root password at the end
nixos-enter --root /mnt -c 'passwd grim'
chown -R 1000:100 /mnt/home/grim        # grim is uid 1000, group users
reboot
```

---

## 3. After first boot

Log in as `grim` in ly, open kitty (`Mod+Return`). The backup is already unpacked in
`~/restore/arch-backup-YYYY-MM-DD/`.

```bash
cd ~/restore/arch-backup-*/ && sha256sum -c SHA256SUMS      # all should say OK

# 1. secrets: SSH keys, rclone/aws config, Wi-Fi (asks the Proton Pass passphrase,
#    then git_me / git_uni passphrases to regenerate their .pub files)
~/nixos-config/restore-secrets.sh secrets.tar.age

# 2. data: Minecraft, SoH, Claude/opencode, Helium, dux state, user services
for f in *.tar.zst; do tar -I zstd -xf "$f" -C ~; done

# 3. GitHub: log in to both accounts (needed for the private doom-config repo)
gh auth login        # Grimlace
gh auth login        # FireSouls25
gh auth switch -u Grimlace

# 4. dotfiles (stow), Doom Emacs, flatpaks, user services
~/nixos-config/bootstrap.sh
```

Then log out and back in so niri + dux pick up the stowed config.

Still to do by hand: `claude` / `opencode` login, `aws login`, `sudo tailscale up`,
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
