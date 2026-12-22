# Desktop utilities that go with the Hyprland session.
{pkgs, ...}: {
  home.packages = with pkgs; [
    wofi
    overskride
    brightnessctl
    networkmanagerapplet
    libnotify
    wlr-randr
    pinned.desktop.nwg-displays # >= 0.4 writes Hyprland's monitors.lua
    wl-clipboard

    xfce.thunar
    xfce.thunar-archive-plugin
    xfce.ristretto
    xfce.tumbler
    xfce.mousepad
    xarchiver
  ];
}
