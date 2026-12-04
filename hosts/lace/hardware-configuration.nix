# PLACEHOLDER so the flake evaluates before install.
# During install, replace with: nixos-generate-config --root /mnt --show-hardware-config
{ lib, modulesPath, ... }: {
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];
  boot.initrd.availableKernelModules = [ "xhci_pci" "thunderbolt" "nvme" "usb_storage" "sd_mod" ];
  boot.kernelModules = [ "kvm-intel" ];
  fileSystems."/"     = { device = "/dev/disk/by-label/nixos"; fsType = "btrfs"; options = [ "subvol=@" "compress=zstd" "noatime" ]; };
  fileSystems."/home" = { device = "/dev/disk/by-label/nixos"; fsType = "btrfs"; options = [ "subvol=@home" "compress=zstd" "noatime" ]; };
  fileSystems."/nix"  = { device = "/dev/disk/by-label/nixos"; fsType = "btrfs"; options = [ "subvol=@nix" "compress=zstd" "noatime" ]; };
  fileSystems."/efi"  = { device = "/dev/disk/by-label/EFI"; fsType = "vfat"; options = [ "umask=0077" ]; };
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
