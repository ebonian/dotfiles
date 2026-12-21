{
  inputs,
  lib,
  pkgs,
  ...
}: {
  # programs.kitty.enable = true; # required for the default Hyprland config

  # Symlink individual config files, but NOT monitors.lua/workspaces.lua
  # so that nwg-displays can write to them. Hyprland 0.57+ reads only Lua.
  home.file = {
    ".config/hypr/hyprland.lua".source = ./hyprland/hyprland.lua;
    ".config/hypr/hyprpaper.conf".source = ./hyprland/hyprpaper.conf; # hyprpaper still uses hyprlang
    # Per file, not the whole directory: ~/.config/hypr/configs is already a
    # real directory, and replacing it with one link makes home-manager move
    # it aside as a backup.
    ".config/hypr/configs/appearance.lua".source = ./hyprland/configs/appearance.lua;
    ".config/hypr/configs/env.lua".source = ./hyprland/configs/env.lua;
    ".config/hypr/configs/exec.lua".source = ./hyprland/configs/exec.lua;
    ".config/hypr/configs/input.lua".source = ./hyprland/configs/input.lua;
    ".config/hypr/configs/keybinds.lua".source = ./hyprland/configs/keybinds.lua;
    ".config/hypr/configs/rules.lua".source = ./hyprland/configs/rules.lua;
    ".config/hypr/scripts".source = ./hyprland/scripts;
    ".config/hypr/wallpapers".source = ./hyprland/wallpapers;
    # Required last by hyprland.lua. Hosts with machine-specific Hyprland
    # settings override this with their own file (see hosts/poon-nixos/home.nix).
    ".config/hypr/host.lua".source = lib.mkDefault (pkgs.writeText "hypr-host.lua" "-- No host-specific Hyprland settings.\n");
  };

  home.pointerCursor = {
    gtk.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 14;
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
  };

  gtk = {
    enable = true;

    theme = {
      package = pkgs.gnome-themes-extra;
      name = "Adwaita-dark";
    };

    iconTheme = {
      package = pkgs.adwaita-icon-theme;
      name = "Adwaita";
    };
  };

  home.packages = [
    inputs.hyprpaper.packages.${pkgs.stdenv.hostPlatform.system}.default
    pkgs.hyprsunset
  ];
}
