{pkgs, ...}: {
  # Enable xserver
  services.xserver.enable = true;

  # SDDM Theme
  environment.systemPackages = [
    pkgs.where-is-my-sddm-theme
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
