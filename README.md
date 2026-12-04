# nixos-config

NixOS for `lace` (Intel TigerLake + GTX 1650 Mobile). System + packages here;
dotfiles stay in [my-dotfiles](https://github.com/Grimlace/my-dotfiles) (stow),
Doom config in [doom-config](https://github.com/Grimlace/doom-config).

## Before wiping Arch
1. Pick a passphrase for the secrets archive and **save it in Proton Pass first**.
2. `./backup.sh --drive`: stages to `~/arch-backup-DATE/`, asks for sudo, then that
   passphrase twice, packs everything into a few `.tar.zst` archives, uploads them to
   `google-drive:backups/arch-backup-DATE` and verifies checksums.
3. Copy `secrets.tar.age` to a USB stick or your phone too (Drive login on the new
   machine is easier if you don't depend on it).

## Install
1. Boot the NixOS ISO, partition: EFI (label `EFI`) + btrfs (label `nixos`) with
   subvolumes `@`, `@home`, `@nix`. Mount at `/mnt`, `/mnt/home`, `/mnt/nix`, `/mnt/efi`.
2. `nixos-generate-config --root /mnt` and copy the generated
   `hardware-configuration.nix` over `hosts/lace/hardware-configuration.nix`
   (the committed one is a placeholder).
3. Set `system.stateVersion` in `hosts/lace/configuration.nix` to the ISO's version.
4. `nixos-install --flake .#lace`, set grim's password, reboot.

## After first boot
1. `rclone config create google-drive drive` then `rclone copy google-drive:backups/arch-backup-DATE ~/restore`
2. `./restore-secrets.sh ~/restore/secrets.tar.age`
3. `gh auth login` (Grimlace, then FireSouls25)
4. `./bootstrap.sh`: stow dotfiles, Doom, mise, flatpaks, user services
5. `for f in ~/restore/*.tar.zst; do tar -I zstd -xf "$f" -C ~; done`

## Day to day
- `sudo nixos-rebuild switch --flake ~/nixos-config#lace`
- `nix flake update` to bump everything
- AppImages: run directly (binfmt), Gear Lever for one-offs, `mkAppImage` in
  `modules/appimage.nix` for ones you keep.
