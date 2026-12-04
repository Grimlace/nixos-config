{
  description = "grim's NixOS — system + packages. Dotfiles stay in ~/.dotfiles (stow).";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # dux shell (formerly DankMaterialShell): niri bar/launcher/lock.
    # Config stays in ~/.dotfiles/dms (stow) -> ~/.config/DankMaterialShell.
    dms = {
      url = "github:duxlabs-dev/dux-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, ... }@inputs:
    let
      # Shared by every machine
      sharedModules = [
        ./modules/common.nix
        ./modules/desktop.nix
        ./modules/apps.nix
        ./modules/appimage.nix
        ./modules/dev.nix
        ./modules/gaming.nix
        ./modules/base.nix
      ];
      # One system per folder in hosts/ (hosts/lace -> .#lace). install.sh adds new ones.
      hosts = builtins.attrNames (nixpkgs.lib.filterAttrs (_: t: t == "directory")
        (builtins.readDir ./hosts));
      mkHost = name: nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [ ./hosts/${name} ] ++ sharedModules;
      };
    in {
      nixosConfigurations = nixpkgs.lib.genAttrs hosts mkHost;
    };
}
