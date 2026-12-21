{pkgs, ...}: {
  # Screen corners plus the floating top islands (workspaces, stats) that
  # replaced Waybar, and their sound / Wi-Fi panels (NetworkManager's nmcli,
  # already on the system). `force` lets `just hypr dev` swap these links for links
  # into the repo, like the Hyprland files.
  home.file.".config/eww" = {
    source = ./eww;
    recursive = true;
    force = true;
  };

  home.packages = [
    pkgs.pinned.desktop.eww
    pkgs.socat # scripts/workspaces.sh listens on Hyprland's event socket
    pkgs.pulseaudio # pactl only (the server is PipeWire): scripts/audio.sh and the sound panel
    pkgs.pinned.desktop.hyprlock # Lock in the session panel (config: hyprland/hyprlock.conf)
    pkgs.pavucontrol # "full mixer" button in the sound panel
  ];
}
