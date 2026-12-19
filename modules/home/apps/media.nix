{pkgs, ...}: {
  home.packages = with pkgs; [
    vlc
    obs-studio
    helvum
    v4l-utils
  ];
}
