{pkgs, ...}: let
  inherit (pkgs.pinned) unstable;
in {
  # Must be system-level: ~/developments/location-spoof's dev shell needs this
  # daemon to see the iPhone at all.
  services.usbmuxd.enable = true;

  # pymobiledevice3's iOS 17+ developer tunnel needs a TUN device.
  boot.kernelModules = ["tun"];

  # Diagnostics (`idevice_id -l`); unstable has 1.4.0, 25.05 an old snapshot.
  environment.systemPackages = [
    unstable.libimobiledevice
  ];
}
