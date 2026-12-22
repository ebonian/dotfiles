{
  inputs,
  lib,
  pkgs,
  ...
}: {
  # Not monitors.lua/workspaces.lua: nwg-displays writes those.
  # `force`: `just hypr dev` re-points these at the repo; a rebuild replaces them without a collision.
  home.file =
    {
      ".config/hypr/hyprland.lua" = {
        source = ./hyprland/hyprland.lua;
        force = true;
      };
      ".config/hypr/hyprpaper.conf" = {
        source = ./hyprland/hyprpaper.conf;
        force = true;
      };
      ".config/hypr/hyprlock.conf" = {
        source = ./hyprland/hyprlock.conf;
        force = true;
      };
      ".config/hypr/scripts" = {
        source = ./hyprland/scripts;
        force = true;
      };
      ".config/hypr/wallpapers".source = ./hyprland/wallpapers;
      # required by hyprland.lua; hosts override it (see hosts/poon-nixos/home.nix)
      ".config/hypr/host.lua" = {
        source = lib.mkDefault (pkgs.writeText "hypr-host.lua" "-- No host-specific Hyprland settings.\n");
        force = true;
      };
    }
    # one link per file: ~/.config/hypr/configs is a real directory home-manager would back up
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
