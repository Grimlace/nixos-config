# lace: laptop, i5-11400H + Intel UHD (TigerLake) + GTX 1650 Mobile, NVMe behind Intel VMD.
{ pkgs, ... }: {
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "lace";

  # Intel iGPU drives the screens; the GTX 1650 wakes only for `nvidia-offload <app>`
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];   # video decode on Intel
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = true;                          # Turing supports the open kernel module
    modesetting.enable = true;
    powerManagement.enable = true;        # save VRAM across suspend/resume
    powerManagement.finegrained = true;   # power the GPU off when idle
    prime = {
      offload = { enable = true; enableOffloadCmd = true; };
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };
  hardware.cpu.intel.updateMicrocode = true;

  system.stateVersion = "26.05";   # install.sh sets this to the ISO's version; never change after
}
