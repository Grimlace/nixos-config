{ pkgs, inputs, ... }:
let system = pkgs.stdenv.hostPlatform.system; in {
  environment.systemPackages = with pkgs; [
    mise gh jujutsu git
    clang cmake raylib ocaml sbcl plantuml
    docker-compose
    inputs.uxn-dsl.packages.${system}.default
    inputs.autolith.packages.${system}.default
    inputs.pi.packages.${system}.default
  ];
  # mise keeps managing node/go/rust/zig/odin/uv… via ~/.config/mise/config.toml;
  # nix-ld (appimage.nix) makes its prebuilt binaries work.
}
