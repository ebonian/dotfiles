# Home-manager groups for this machine (modules/home/core and users/poon/home.nix
# are always included by lib/mkHost.nix).
{
  imports = [
    ../../modules/home/desktop
    ../../modules/home/browsers
    ../../modules/home/dev
    ../../modules/home/apps
  ];

  # G14-only Hyprland lines (asusctl, supergfxctl, panel scale).
  home.file.".config/hypr/host.conf".source = ./hyprland.conf;
}
