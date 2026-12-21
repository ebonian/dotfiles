{
  inputs,
  lib,
  pkgs,
  ...
}: {
  # programs.kitty.enable = true; # required for the default Hyprland config

  # Symlink individual config files, but NOT monitors.lua/workspaces.lua
  # so that nwg-displays can write to them. Hyprland 0.57+ reads only Lua.
  #
  # `force` on everything `just hypr dev` re-points at the repo (scripts/hypr.sh):
  # a rebuild then replaces those links instead of flagging a collision.
  home.file =
    {
      ".config/hypr/hyprland.lua" = {
        source = ./hyprland/hyprland.lua;
        force = true;
      };
      ".config/hypr/hyprpaper.conf" = {
        source = ./hyprland/hyprpaper.conf; # hyprpaper still uses hyprlang
        force = true;
      };
      ".config/hypr/hyprlock.conf" = {
        source = ./hyprland/hyprlock.conf; # hyprlock still uses hyprlang too
        force = true;
      };
      ".config/hypr/scripts" = {
        source = ./hyprland/scripts;
        force = true;
      };
      ".config/hypr/wallpapers".source = ./hyprland/wallpapers;
      # Required last by hyprland.lua. Hosts with machine-specific Hyprland
      # settings override this with their own file (see hosts/poon-nixos/home.nix).
      ".config/hypr/host.lua" = {
        source = lib.mkDefault (pkgs.writeText "hypr-host.lua" "-- No host-specific Hyprland settings.\n");
        force = true;
      };
    }
    # Every configs/*.lua, one link per file, so a new file only needs
    # `git add` plus its require() in hyprland.lua. Not one link for the whole
    # directory: ~/.config/hypr/configs is already a real directory, and
    # home-manager would move it aside as a backup.
    // lib.mapAttrs' (name: _:
      lib.nameValuePair ".config/hypr/configs/${name}" {
        source = ./hyprland/configs/${name};
        force = true;
      })
    (lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".lua" name)
      (builtins.readDir ./hyprland/configs));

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
