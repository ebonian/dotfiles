# grimblast + satty; keybinds in hyprland/configs/keybinds.lua
{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  shotDir = "${config.home.homeDirectory}/Pictures/Screenshots";
in {
  home.packages = [
    # grimblast bundles nixpkgs' hyprctl; use the patched Hyprland we run
    (pkgs.grimblast.override {hyprland = osConfig.programs.hyprland.package;})
    pkgs.satty
  ];

  # grim fails if the directory is missing
  home.activation.screenshotDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p ${lib.escapeShellArg shotDir}
  '';

  xdg.configFile."satty/config.toml".text = ''
    [general]
    early-exit = true
    copy-command = "wl-copy"
    action-on-enter = "save-to-clipboard"
    output-filename = "${shotDir}/satty-%Y-%m-%d_%H-%M-%S.png"
    corner-roundness = 0
  '';
}
