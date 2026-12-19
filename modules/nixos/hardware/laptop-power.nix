# Laptops: TLP power management, powertop auto-tune, USB autosuspend.
# Per-machine TLP limits (CPU frequencies etc.) belong in the host.
{
  # Power Management
  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
  };

  # Battery Optimization
  powerManagement.powertop.enable = true;

  # Enable laptop mode for power saving
  powerManagement.enable = true;

  # NVMe I/O scheduler and USB power management via udev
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
