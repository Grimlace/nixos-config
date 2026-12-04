{ pkgs, ... }:
let
  # Declarative AppImages: drop the file in ./appimages/ (git-lfs or just keep it
  # out of git and use fetchurl with a hash). Each becomes a real package with a
  # .desktop entry and shows up in the DMS launcher.
  mkAppImage = { pname, version, src, desktopName ? pname }:
    let
      contents = pkgs.appimageTools.extractType2 { inherit pname version src; };
    in pkgs.appimageTools.wrapType2 {
      inherit pname version src;
      extraInstallCommands = ''
        install -Dm444 ${contents}/*.desktop -t $out/share/applications 2>/dev/null || true
        cp -r ${contents}/usr/share/icons $out/share/ 2>/dev/null || true
      '';
    };

  t3code = mkAppImage {
    pname = "t3code";
    version = "0.1.8";
    src = pkgs.fetchurl {
      url = "https://github.com/pingdotgg/t3code/releases/download/v0.1.8/T3-Code-x86_64.AppImage"; # check real URL
      hash = pkgs.lib.fakeHash; # nix build tells you the real hash
    };
  };
in {
  # 1) Any random AppImage just runs: ./Foo.AppImage (binfmt + FHS env)
  programs.appimage = { enable = true; binfmt = true; };

  # 2) Ad-hoc GUI manager for one-offs (integrates into menu, updates)
  environment.systemPackages = [ pkgs.gearlever /* t3code */ ];

  # 3) Pre-built binaries from mise/uv/curl installers (claude, herdr, rbx-studio-mcp…)
  programs.nix-ld.enable = true;
}
