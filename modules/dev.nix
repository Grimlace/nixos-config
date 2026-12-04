{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [ gh git jujutsu ];

  # Replaces mise: each project gets a flake.nix devShell + `.envrc` with `use flake`,
  # and its toolchain (node, go, rust, zig, odin, uv...) loads when you cd in.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
