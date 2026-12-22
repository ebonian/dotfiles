# ASUS ROG Zephyrus G14 (GA403UV): host-specific settings only; shared config is in modules/.
{pkgs, ...}: let
  g14_patches = fetchGit {
    url = "https://gitlab.com/dragonn/linux-g14";
    ref = "6.14";
    rev = "c75ff27d0e3a7faf7f50c04a8a23014909e70980";
  };
in {
  imports = [
    ./hardware-configuration.nix

    ../../modules/nixos/desktop
    ../../modules/nixos/dev
    ../../modules/nixos/hardware/amd-cpu.nix
    ../../modules/nixos/hardware/laptop-power.nix
    ../../modules/nixos/hardware/nvidia-prime.nix
    ../../modules/nixos/hardware/bluetooth.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # The RTC comes back from power-off with a stale date. Loading rtc_cmos in initrd applies it
  # before timesyncd advances the clock, so the clock never jumps backwards (breaks Tailscale TLS).
  boot.initrd.kernelModules = ["rtc_cmos"];

  boot.kernelPackages = pkgs.linuxPackages_6_14;
  boot.kernelPatches = map (patch: {inherit patch;}) [
    "${g14_patches}/0001-acpi-proc-idle-skip-dummy-wait.patch"
    "${g14_patches}/0040-workaround_hardware_decoding_amdgpu.patch"
    "${g14_patches}/0070-acpi-x86-s2idle-Add-ability-to-configure-wakeup-by-A.patch"
    "${g14_patches}/sys-kernel_arch-sources-g14_files-0004-more-uarches-for-kernel-6.8-rc4+.patch"
    "${g14_patches}/sys-kernel_arch-sources-g14_files-0047-asus-nb-wmi-Add-tablet_mode_sw-lid-flip.patch"
    "${g14_patches}/sys-kernel_arch-sources-g14_files-0048-asus-nb-wmi-fix-tablet_mode_sw_int.patch"
    "${g14_patches}/v2-0002-hid-asus-change-the-report_id-used-for-HID-LED-co.patch"
  ];

  # HDMI is wired to the RTX 4060, so the port only exists with the NVIDIA driver loaded.
  hardware.nvidia.prime = {
    amdgpuBusId = "PCI:101:0:0"; # 65:00.0
    nvidiaBusId = "PCI:1:0:0"; # 01:00.0
  };

  networking.hostName = "poon-nixos";
  # Don't enable iwd: running it alongside NM's wpa_supplicant causes periodic latency spikes.
  # MT7921 power-save causes latency spikes (Moonlight hitching). NM doesn't reliably apply it
  # to the driver, so a dispatcher script forces it off on every interface-up.
  networking.networkmanager.wifi.powersave = false;
  networking.networkmanager.dispatcherScripts = [
    {
      type = "basic";
      source = pkgs.writeShellScript "wifi-powersave-off" ''
        # Match by sysfs, not by name: the interface was renamed once (wlan0 -> wlp3s0).
        if [ "$2" = "up" ] && [ -e "/sys/class/net/$1/wireless" ]; then
          ${pkgs.iw}/bin/iw dev "$1" set power_save off
        fi
      '';
    }
  ];

  # Expo (8081, 19000-19001) and Minecraft (25565).
  networking.firewall.allowedTCPPorts = [8081 19000 19001 25565];
  networking.firewall.allowedUDPPorts = [8081 19000 19001 25565];

  environment.systemPackages = [
    pkgs.linuxKernel.packages.linux_6_15.cpupower
  ];

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024; # MB
    }
  ];

  # Generic TLP setup is in modules/nixos/hardware/laptop-power.nix.
  services.tlp.settings = {
    CPU_SCALING_GOVERNOR_ON_AC = "performance";
    CPU_SCALING_GOVERNOR_ON_BAT = "powersave";

    CPU_SCALING_MIN_FREQ_ON_AC = 400000;
    CPU_SCALING_MAX_FREQ_ON_AC = 5263000;
    CPU_SCALING_MIN_FREQ_ON_BAT = 400000;
    CPU_SCALING_MAX_FREQ_ON_BAT = 1800000;

    # No PLATFORM_PROFILE_*: it fights asusd, which owns platform_profile.

    CPU_MIN_PERF_ON_AC = 0;
    CPU_MAX_PERF_ON_AC = 100;
    CPU_MIN_PERF_ON_BAT = 0;
    CPU_MAX_PERF_ON_BAT = 30;

    CPU_BOOST_ON_AC = 1;
    CPU_BOOST_ON_BAT = 0;

    # No charge thresholds: asusd owns them (tlp-sleep would reset them on every resume).
  };

  # The ACPI AC object only tracks the barrel jack, so TLP treats USB-C PD charging as battery.
  # Drive TLP's mode from BAT1's charge status instead (check with `tlp-stat -s`).
  systemd.services.tlp-power-source-sync = {
    description = "Sync TLP AC/battery mode with BAT1 charge status (USB-C PD workaround)";
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "tlp-power-source-sync" ''
        # Let TLP's own udev rule run first, then override it.
        sleep 2
        status=$(cat /sys/class/power_supply/BAT1/status 2>/dev/null || echo Unknown)
        case "$status" in
          Charging | Full | "Not charging") mode=ac ;;
          Discharging) mode=bat ;;
          *) exit 0 ;;
        esac

        # Debounce: BAT1 emits a uevent per 1% tick; skip if TLP's last applied mode already matches.
        case "$(cat /run/tlp/manual_mode 2>/dev/null)" in
          0) current=ac ;;
          1) current=bat ;;
          *) current=none ;;
        esac
        [ "$current" = "$mode" ] && exit 0

        exec ${pkgs.tlp}/bin/tlp "$mode"
      '';
    };
  };

  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", ACTION=="change", KERNEL=="BAT1", TAG+="systemd", ENV{SYSTEMD_WANTS}+="tlp-power-source-sync.service"
  '';

  services.asusd = {
    enable = true;
    enableUserService = true;
  };
  services.supergfxd.enable = true;
  systemd.services.supergfxd.path = [pkgs.pciutils];

  # The upstream unit has no WantedBy.
  systemd.services.asusd.wantedBy = ["multi-user.target"];

  # Passwordless pkexec for the battery charge-limit toggle.
  security.sudo.extraRules = [
    {
      users = ["poon"];
      commands = [
        {
          command = "${pkgs.polkit}/bin/pkexec";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];

  system.stateVersion = "25.05";
}
