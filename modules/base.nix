{ pkgs, ... }: {
  # Everyday CLI tools NixOS doesn't ship by default
  environment.systemPackages = with pkgs; [
    wget file tree jq lsof psmisc            # psmisc: killall, fuser, pstree
    pciutils usbutils lm_sensors smartmontools iw
    ntfs3g exfatprogs e2fsprogs              # read/format Windows/USB/ext4 drives
    p7zip unrar
    playerctl                                # media keys
    imv                                      # image viewer
  ];

  # Laptop + desktop plumbing that a full DE would normally turn on
  services.upower.enable = true;    # battery info (dux battery widget)
  services.udisks2.enable = true;   # mount USB drives without sudo
  services.gvfs.enable = true;      # trash, MTP phones, network shares
  services.fwupd.enable = true;     # firmware updates: fwupdmgr update
  services.thermald.enable = true;  # Intel CPU thermal management
  hardware.enableRedistributableFirmware = true;
}
