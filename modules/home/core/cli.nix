# Terminal tools.
{pkgs, ...}: let
  inherit (pkgs.pinned) unstable;
in {
  home.packages = with pkgs; [
    neovim
    eza
    yq
    jq
    ripgrep
    bat
    btop
    meow
    ttyper
    nmap
    dcfldd
    ffmpeg
    cloudflared
    unstable.lazyssh

    zip
    unzip
    p7zip # 7z support
    unrar # RAR support
  ];
}
