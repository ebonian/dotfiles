# Hyprland desktop: compositor config, bar, launcher, notifications, terminal,
# file manager and Wayland utilities.
{
  imports = [
    ./hyprland.nix
    ./waybar.nix
    ./dunst.nix
    ./eww.nix
    ./tofi.nix
    ./ghostty.nix
    ./clipboard-bridge.nix
    ./packages.nix
  ];
}
