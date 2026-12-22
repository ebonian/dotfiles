# Home-manager groups for this machine (core is always included by lib/mkHost.nix).
{
  imports = [
    ../../modules/home/desktop
    ../../modules/home/browsers
    ../../modules/home/dev
    ../../modules/home/apps
  ];

  # G14-only Hyprland settings.
  home.file.".config/hypr/host.lua".source = ./hyprland.lua;
}
