# Screenshots: grimblast captures (area / window / monitor, with screen
# freeze), satty annotates. Keybinds live in hyprland/configs/keybinds.lua.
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
    # grimblast's wrapper bundles its own hyprctl (nixpkgs' Hyprland, 0.49 at
    # time of writing); use the patched Hyprland we actually run instead.
    (pkgs.grimblast.override {hyprland = osConfig.programs.hyprland.package;})
    pkgs.satty
  ];

  # grimblast saves here (via XDG_SCREENSHOTS_DIR in the keybinds); grim
  # fails if the directory is missing.
  home.activation.screenshotDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p ${lib.escapeShellArg shotDir}
  '';

  xdg.configFile."satty/config.toml".text = ''
    [general]
    # Close after copying or saving
    early-exit = true
    copy-command = "wl-copy"
    # Enter = copy to clipboard; Ctrl+S = save to output-filename
    action-on-enter = "save-to-clipboard"
    output-filename = "${shotDir}/satty-%Y-%m-%d_%H-%M-%S.png"
    # Square rectangles, matching the gapless square windows
    corner-roundness = 0
  '';
}
