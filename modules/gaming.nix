{ pkgs, ... }: {
  programs.steam.enable = true;
  programs.gamemode.enable = true;
  services.flatpak.enable = true; # Sober / Vinegar (Roblox) stay on Flatpak
  environment.systemPackages = with pkgs; [
    prismlauncher heroic cemu wineWow64Packages.staging
  ];
}
