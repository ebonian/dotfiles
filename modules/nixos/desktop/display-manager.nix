{pkgs, ...}: {
  services.xserver.enable = true;

  environment.systemPackages = [
    # hyprlock.conf copies this look; the default cursor color is "random".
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

  services.displayManager.sddm = {
    enable = true;
    theme = "where_is_my_sddm_theme";
    package = pkgs.kdePackages.sddm;
  };
}
