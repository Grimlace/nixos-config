{ pkgs, inputs, ... }: {
  imports = [ inputs.dms.nixosModules.dank-material-shell ];

  programs.niri.enable = true;
  programs.dank-material-shell.enable = true;

  services.displayManager.ly.enable = true;  # you have ly installed; or use DMS greeter

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gnome pkgs.xdg-desktop-portal-gtk ];
  };

  environment.systemPackages = with pkgs; [
    xwayland-satellite wl-clipboard matugen satty
    kitty ghostty
    pavucontrol brightnessctl
  ];

  # Replaces the Fonts/ folder + zip committed in ~/.dotfiles
  fonts.packages = with pkgs; [
    maple-mono.NF
    noto-fonts noto-fonts-cjk-sans noto-fonts-color-emoji
  ];
}
