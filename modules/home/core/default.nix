# Every machine gets this group (imported by lib/mkHost.nix).
{
  imports = [
    ./cli.nix
    ./zsh.nix
    ./tmux.nix
    ./fastfetch.nix
  ];
}
