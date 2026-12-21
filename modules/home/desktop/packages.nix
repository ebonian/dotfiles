# Desktop utilities that go with the Hyprland session.
{pkgs, ...}: {
  home.packages = with pkgs; [
    wofi
    overskride
    brightnessctl
    networkmanagerapplet
    libnotify
    grim
    slurp
    swappy
    wlr-randr # Wayland replacement for xrandr
    pinned.desktop.nwg-displays # display layout GUI; >= 0.4 writes Hyprland's monitors.lua
    wl-clipboard

    xfce.thunar
    xfce.thunar-archive-plugin # Right-click archive/extract in Thunar
    xfce.ristretto
    xfce.tumbler
    xfce.mousepad
    xarchiver # Archive manager GUI
  ];
}
