# Shared by every host: user, locale, keyboard, Nix settings, core services.
# Machine-specific bits (hardware, GPU, hostname, stateVersion) live in hosts/<name>/.
{ pkgs, ... }: {
  time.timeZone = "America/Bogota";
  # English UI, Colombian formats (same as Arch)
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_NUMERIC = "es_CO.UTF-8";     LC_TIME = "es_CO.UTF-8";
    LC_MONETARY = "es_CO.UTF-8";    LC_PAPER = "es_CO.UTF-8";
    LC_NAME = "es_CO.UTF-8";        LC_ADDRESS = "es_CO.UTF-8";
    LC_TELEPHONE = "es_CO.UTF-8";   LC_MEASUREMENT = "es_CO.UTF-8";
    LC_IDENTIFICATION = "es_CO.UTF-8";
  };
  i18n.supportedLocales = [ "en_US.UTF-8/UTF-8" "es_CO.UTF-8/UTF-8" ];

  # Latin American keyboard: TTY, ly and X apps (niri sets it too, in its config)
  console.keyMap = "la-latin1";
  services.xserver.xkb.layout = "latam";

  # No swap partition: compressed swap in RAM instead
  zramSwap.enable = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.efiSysMountPoint = "/efi";   # install.sh mounts the ESP here
  boot.kernelPackages = pkgs.linuxPackages_latest;

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "grim" ];
  };
  nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 14d"; };
  nixpkgs.config.allowUnfree = true;

  users.users.grim = {
    isNormalUser = true;
    uid = 1000;   # README's install step chowns /home/grim to this
    extraGroups = [ "wheel" "networkmanager" "video" "audio" ];
    shell = pkgs.nushell;   # login shell
  };
  environment.shells = [ pkgs.nushell ];
  programs.fish.enable = true;   # second shell (completions + vendor config)
  programs.bash.completion.enable = true;

  hardware.graphics.enable = true;

  # --- Core services ---
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;     # replaces firewalld
  hardware.bluetooth.enable = true;
  services.power-profiles-daemon.enable = true;
  services.earlyoom.enable = true;
  services.avahi = { enable = true; nssmdns4 = true; };
  services.tailscale = {
    enable = true;          # tailscaled starts at boot
    openFirewall = true;    # WireGuard UDP port
  };
  # Devices on your tailnet (phone, AWS boxes) can reach services here, e.g. a Rex server.
  # Logging in isn't needed: restore-secrets.sh restores this machine's Tailscale identity.
  networking.firewall.trustedInterfaces = [ "tailscale0" ];
  services.fstrim.enable = true;
  services.btrfs.autoScrub.enable = true;
  services.pipewire = { enable = true; alsa.enable = true; pulse.enable = true; };
}
