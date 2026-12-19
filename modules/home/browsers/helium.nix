{pkgs, ...}: {
  home.packages = [
    pkgs.helium # Helium browser (wrapped upstream AppImage, pkgs/helium.nix)
  ];
}
