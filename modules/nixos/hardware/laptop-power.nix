# Per-machine TLP limits (CPU frequencies etc.) belong in the host.
{
  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
  };

  powerManagement.powertop.enable = true;
  powerManagement.enable = true;

  services.udev.extraRules = ''
    # Set none scheduler for NVMe devices (optimal for NVMe SSDs)
    ACTION=="add|change", KERNEL=="nvme[0-9]n[0-9]", ATTR{queue/scheduler}="none"

    # USB autosuspend for power saving (exclude input devices)
    ACTION=="add", SUBSYSTEM=="usb", TEST=="power/control", ATTR{power/control}="auto"
    # Keep USB input devices awake
    ACTION=="add", SUBSYSTEM=="usb", ATTR{product}=="*[Kk]eyboard*", ATTR{power/control}="on"
    ACTION=="add", SUBSYSTEM=="usb", ATTR{product}=="*[Mm]ouse*", ATTR{power/control}="on"
  '';
}
