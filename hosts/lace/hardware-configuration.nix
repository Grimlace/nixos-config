# Hardware for this laptop (i5-11400H, Intel UHD + GTX 1650 Mobile, NVMe behind Intel VMD,
# Realtek RTL8852AE Wi-Fi). Detected from the running system; filesystems use the labels
# install.sh creates (EFI, nixos), so this file works unchanged after a reformat.
{ lib, modulesPath, ... }:
let
  btrfs = subvol: {
    device = "/dev/disk/by-label/nixos";
    fsType = "btrfs";
    options = [ "subvol=${subvol}" "compress=zstd" "noatime" ];
  };
in {
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  # vmd: the NVMe sits behind Intel VMD; without it in the initrd the disk isn't found.
  boot.initrd.availableKernelModules = [
    "vmd" "nvme" "xhci_pci" "thunderbolt" "usb_storage" "uas" "sd_mod" "sdhci_pci"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-intel" ];
  boot.extraModulePackages = [ ];

  fileSystems."/"     = btrfs "@";
  fileSystems."/home" = btrfs "@home";
  fileSystems."/nix"  = btrfs "@nix";
  fileSystems."/efi"  = {
    device = "/dev/disk/by-label/EFI";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  swapDevices = [ ];   # zram instead (configuration.nix)

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault true;
}
