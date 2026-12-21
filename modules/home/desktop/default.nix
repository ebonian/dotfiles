# Hyprland desktop: compositor config, bar, launcher, notifications, terminal,
# file manager and Wayland utilities.
{
  imports = [
    ./hyprland.nix
    ./dunst.nix
    ./eww.nix
    ./tofi.nix
    ./ghostty.nix
    ./clipboard-bridge.nix
    ./screenshot.nix
    ./packages.nix
  ];
}
