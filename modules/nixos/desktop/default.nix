# Graphical desktop: Hyprland on Wayland, SDDM, sound, keyring, theming.
{
  imports = [
    ./hyprland.nix
    ./display-manager.nix
    ./keyring.nix
    ./audio.nix
    ./theme.nix
    ./storage.nix
    ./apps.nix
  ];
}
