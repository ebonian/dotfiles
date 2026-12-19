{pkgs, ...}: let
  inherit (pkgs.pinned) unstable;
in {
  # usbmuxd is the USB multiplexing daemon that every iOS-over-USB tool talks to.
  # It owns /var/run/usbmuxd and is the only process allowed to claim the iPhone's
  # USB interface, so pymobiledevice3 (and libimobiledevice) cannot see the device
  # at all until it is running -- an unlocked, trusted, plugged-in phone shows up
  # in `lsusb` and nowhere else.
  #
  # This has to live at the system level: a `nix develop` shell can neither create
  # that socket nor claim the interface. That is why the flake in
  # ~/developments/location-spoof only ships the client side and depends on this
  # module for the daemon. Left on the 25.05 usbmuxd deliberately -- it is
  # identical to unstable's (both are the 1.1.1 2023-05-05 snapshot; upstream has
  # not cut a release since), so pulling it from unstable would buy nothing.
  services.usbmuxd.enable = true;

  # `pymobiledevice3 lockdown start-tunnel` builds a userspace TUN device to carry
  # the RemoteXPC tunnel that iOS 17+ requires for any developer service,
  # simulate-location included. Without the tun module loaded, tunnel setup fails
  # with an opaque /dev/net/tun error.
  boot.kernelModules = ["tun"];

  # Diagnostics only, and from unstable because this one genuinely moved: 25.05
  # still carries a 1.3.0 snapshot, unstable has the 1.4.0 release. When a spoof
  # run misbehaves the first question is always "does the host see the phone at
  # all"; `idevice_id -l` answers that in one line and separates
  # usbmuxd/pairing faults from pymobiledevice3 faults.
  environment.systemPackages = [
    unstable.libimobiledevice
  ];
}
