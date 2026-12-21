# Home-manager groups for this machine (modules/home/core and users/poon/home.nix
# are always included by lib/mkHost.nix).
{
  imports = [
    ../../modules/home/desktop
    ../../modules/home/browsers
    ../../modules/home/dev
    ../../modules/home/apps
  ];

  # G14-only Hyprland settings (asusctl, supergfxctl, panel scale/refresh).
  home.file.".config/hypr/host.lua".source = ./hyprland.lua;
}
