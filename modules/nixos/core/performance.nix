{
  config,
  pkgs,
  lib,
  ...
}: {
  services.fstrim = {
    enable = true;
    interval = "weekly";
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 10;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 5;
    "vm.dirty_writeback_centisecs" = 1500;

    "net.core.rmem_max" = 134217728;
    "net.core.wmem_max" = 134217728;
    "net.ipv4.tcp_rmem" = "4096 87380 67108864";
    "net.ipv4.tcp_wmem" = "4096 65536 67108864";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.core.default_qdisc" = "fq";

    "fs.inotify.max_user_watches" = 524288;
    "fs.inotify.max_user_instances" = 512;
    "fs.file-max" = 2097152;

    # Pipe form, not /dev/null: a plain path is opened in the crashing process's
    # namespace, so a crash in a sandbox can leave a root-owned file as host /dev/null.
    "kernel.core_pattern" = "|${pkgs.coreutils}/bin/true";
  };

  nix.settings = {
    auto-optimise-store = true;
    max-jobs = "auto";
    cores = lib.mkDefault 6; # leave 2 of the G14's 8 cores free
    builders-use-substitutes = true;
    compress-build-log = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  services.journald.extraConfig = ''
    SystemMaxUse=500M
    SystemMaxFileSize=50M
    MaxRetentionSec=7day
  '';

  zramSwap = {
    enable = true;
    memoryPercent = 50;
    algorithm = "zstd";
  };

  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 5;
    extraArgs = [
      "-g"
      "--avoid"
      "^(Hyprland|sddm|systemd.*|dbus.*|pipewire.*|wireplumber)$"
    ];
  };

  systemd.coredump.enable = false;
  systemd.services.systemd-udev-settle.enable = false;
  systemd.extraConfig = ''
    DefaultTimeoutStopSec=10s
    DefaultTimeoutStartSec=10s
  '';
}
