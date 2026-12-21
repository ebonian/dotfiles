{pkgs, ...}: {
  # Enable xserver
  services.xserver.enable = true;

  # SDDM Theme
  environment.systemPackages = [
    # hyprlock (modules/home/desktop/hyprland/hyprlock.conf) copies this look.
    # The password cursor stays white instead of the default "random", a new
    # color on every keystroke.
    (pkgs.where-is-my-sddm-theme.override {
      themeConfig.General.passwordCursorColor = "#ffffff";
    })
    (
      pkgs.catppuccin-sddm.override {
        flavor = "mocha";
        font = "Noto Sans";
        fontSize = "9";
      }
    )
  ];

  # Enable SDDM
  services.displayManager.sddm = {
    enable = true;
    theme = "where_is_my_sddm_theme";
    package = pkgs.kdePackages.sddm;
  };
}
