# Editors and IDEs. VSCodium and Zed come from the nixpkgs-editors pin.
{pkgs, ...}: let
  inherit (pkgs.pinned) dev;
in {
  imports = [
    ./vscodium.nix
    ./zed.nix
  ];

  home.packages = [
    dev.code-cursor.fhs
    dev.antigravity-fhs
    dev.pencil
  ];
}
