{pkgs, ...}: let
  inherit (pkgs.pinned) unstable;
in {
  home.packages = with pkgs; [
    telegram-desktop
    unstable.legcord
  ];
}
