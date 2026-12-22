{pkgs, ...}: {
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  # battery reporting for headphones
  hardware.bluetooth.settings = {
    General = {
      Experimental = true;
    };
  };

  # MediaTek MT7922 firmware
  hardware.enableRedistributableFirmware = true;

  services.blueman.enable = true;
}
