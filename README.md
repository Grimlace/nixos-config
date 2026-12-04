# nixos-config

NixOS for `lace` (Intel TigerLake + GTX 1650 Mobile). System + packages here;
dotfiles stay in [my-dotfiles](https://github.com/Grimlace/my-dotfiles) (stow),
Doom config in [doom-config](https://github.com/Grimlace/doom-config).

## Before wiping Arch
1. `./backup.sh /run/media/grim/<drive>`: asks for sudo, then a passphrase for
   `secrets.tar.age`. **Save that passphrase in Proton Pass first.**

## Install
1. Boot the NixOS ISO, partition: EFI (label `EFI`) + btrfs (label `nixos`) with
   subvolumes `@`, `@home`, `@nix`. Mount at `/mnt`, `/mnt/home`, `/mnt/nix`, `/mnt/efi`.
2. `nixos-generate-config --root /mnt` and copy the generated
   `hardware-configuration.nix` over `hosts/lace/hardware-configuration.nix`
   (the committed one is a placeholder).
3. Set `system.stateVersion` in `hosts/lace/configuration.nix` to the ISO's version.
4. `nixos-install --flake .#lace`, set grim's password, reboot.

## After first boot
1. `./restore-secrets.sh <backup>/secrets.tar.age`
2. `gh auth login` (Grimlace, then FireSouls25)
3. `./bootstrap.sh`: stow dotfiles, Doom, mise, flatpaks, user services
4. Copy the rest of the backup back (Documents, Minecraft, SoH, Helium, ~/.claude, opencode).

## Day to day
- `sudo nixos-rebuild switch --flake ~/nixos-config#lace`
- `nix flake update` to bump everything
- AppImages: run directly (binfmt), Gear Lever for one-offs, `mkAppImage` in
  `modules/appimage.nix` for ones you keep.
