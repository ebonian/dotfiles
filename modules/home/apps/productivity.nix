{pkgs, ...}: let
  inherit (pkgs.pinned) productivity;
in {
  home.packages = with pkgs; [
    productivity.obsidian
    libreoffice-qt6-fresh
    bitwarden-desktop
    galculator
  ];
}
