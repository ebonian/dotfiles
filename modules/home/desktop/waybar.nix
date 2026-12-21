{
  inputs,
  pkgs,
  ...
}: {
  programs.waybar = {
    enable = true;
    # >= 0.16: older waybar sends pre-Lua dispatches, so clicking a workspace
    # button does nothing on Hyprland 0.55+ (Alexays/Waybar#5008).
    package = pkgs.pinned.desktop.waybar;
  };

  home.file.".config/waybar" = {
    source = ./waybar;
    recursive = true;
  };

  home.packages = with pkgs; [
    pavucontrol
  ];
}
