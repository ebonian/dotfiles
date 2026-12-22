{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    vim
    wget
    nixd
    nil
    alejandra
    kitty
    gcc
    file
    killall
    just
    gum # used by `just clean`
  ];

  # pinentry-qt: the gnome3 one closes at once under Hyprland.
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
    pinentryPackage = pkgs.pinentry-qt;
  };
  programs.git = {
    enable = true;
    lfs.enable = true;
  };

  services.printing.enable = true;
  services.upower.enable = true;

  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };
}
