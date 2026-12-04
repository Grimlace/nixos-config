{ pkgs, inputs, ... }:
let system = pkgs.stdenv.hostPlatform.system; in {
  environment.systemPackages = with pkgs; [
    inputs.helium.packages.${system}.default   # niri binds Mod+B -> `helium`

    # Doom Emacs: Emacs + Doom's external deps. Doom itself is cloned by bootstrap.sh.
    ((emacsPackagesFor emacs-pgtk).emacsWithPackages (e: [ e.vterm ]))
    ripgrep fd git aspell aspellDicts.en aspellDicts.es
    cmake gnumake gcc libtool   # ghostel/vterm native module compilation

    # from your home-manager packages/*.nix
    yazi starship fastfetch eza zoxide bat fzf unzip zip btop
    stow helix neovim tmux
    vscodium vesktop obs-studio gimp krita libreoffice mpv
    rclone onedrive
    proton-pass age   # password manager app; age decrypts secrets.tar.age
  ];

  # SSH agent: gcr-ssh-agent (enabled by the niri module) + AddKeysToAgent in
  # ~/.ssh/config -> graphical passphrase prompt once per login.
}
