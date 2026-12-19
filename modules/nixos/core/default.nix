# Every host gets this group (imported by lib/mkHost.nix).
{
  imports = [
    ./nix.nix
    ./locale.nix
    ./fonts.nix
    ./networking.nix
    ./tailscale.nix
    ./programs.nix
    ./zsh.nix
    ./zoxide.nix
    ./performance.nix
  ];
}
