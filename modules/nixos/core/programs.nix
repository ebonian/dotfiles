{pkgs, ...}: {
  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    nixd
    nil
    alejandra
    kitty
    gcc
    file
    killall
    just # runs the recipes in the repo's justfile
    gum # interactive picker used by `just clean`
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };
  programs.git = {
    enable = true;
    lfs.enable = true;
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.upower.enable = true;

  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };
}
