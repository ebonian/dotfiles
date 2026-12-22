{pkgs, ...}: {
  # `force`: `just hypr dev` swaps these for links into the repo
  home.file.".config/eww" = {
    source = ./eww;
    recursive = true;
    force = true;
  };

  home.packages = [
    pkgs.pinned.desktop.eww
    pkgs.socat # scripts/workspaces.sh listens on Hyprland's event socket
    pkgs.pulseaudio # only for pactl; the server is PipeWire
    pkgs.pinned.desktop.hyprlock # the session panel's Lock
    pkgs.pavucontrol # "full mixer" button in the sound panel
  ];
}
