{pkgs, ...}: let
  inherit (pkgs.pinned) unstable;
in {
  home.packages = with pkgs; [
    telegram-desktop
    unstable.legcord
    laab # LINE client (pkgs/laab/)
  ];

  # Loaded as a user stylesheet by pkgs/laab/user-css.patch.
  xdg.configFile."laab/user.css".source = ./laab-amoled.css;
}
