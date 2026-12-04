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

    # Your own flakes you currently `nix profile install`:
    uxn-dsl.url = "github:Firesouls25/uxn-dsl";
    autolith.url = "github:lambda-symbolics/autolith";
    pi.url = "github:lukasl-dev/pi.nix";
  };

  outputs = { nixpkgs, ... }@inputs: {
    nixosConfigurations.lace = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        ./hosts/lace/configuration.nix
        ./modules/desktop.nix
        ./modules/apps.nix
        ./modules/appimage.nix
        ./modules/dev.nix
        ./modules/gaming.nix
      ];
    };
  };
}
