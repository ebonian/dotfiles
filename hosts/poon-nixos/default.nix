# ASUS ROG Zephyrus G14 (GA403UV, 2024): Ryzen 9 8945HS + Radeon 780M iGPU,
# RTX 4060 dGPU, MediaTek Wi-Fi/Bluetooth. Only settings that are specific
# to this machine live here; everything shared comes from modules/.
{pkgs, ...}: let
  g14_patches = fetchGit {
    url = "https://gitlab.com/dragonn/linux-g14";
    ref = "6.14";
    rev = "c75ff27d0e3a7faf7f50c04a8a23014909e70980";
  };
in {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix

    ../../modules/nixos/desktop
    ../../modules/nixos/dev
    ../../modules/nixos/hardware/amd-cpu.nix
    ../../modules/nixos/hardware/laptop-power.nix
    ../../modules/nixos/hardware/nvidia-prime.nix
    ../../modules/nixos/hardware/bluetooth.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # This machine's RTC comes back from a power-off reading 2025-06-09, and
  # rtc_cmos is loaded late enough (by udev, after PID1 and timesyncd have
  # already advanced the clock to the last known good time) that its
  # CONFIG_RTC_HCTOSYS write drags the system clock ~14 months backwards. A
  # stale clock fails TLS validity against the Tailscale control plane, so
  # tailscaled never gets a netmap, so MagicDNS stays dead until timesyncd
  # finally syncs. Applying the RTC in initrd puts it *before* those bumps, so
  # they win and the clock only ever moves forward.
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

  # The G14's HDMI port is wired to the RTX 4060, not the AMD iGPU, so without
  # an NVIDIA driver the port doesn't exist at all. supergfxd (Hybrid mode)
  # blacklists nouveau and expects the proprietary driver, so it must be here.
  # PRIME offload keeps the iGPU rendering and lets the dGPU runtime-suspend
  # when nothing is plugged in.
  hardware.nvidia.prime = {
    amdgpuBusId = "PCI:101:0:0"; # 65:00.0
    nvidiaBusId = "PCI:1:0:0"; # 01:00.0
  };

  # Networking
  networking.hostName = "poon-nixos"; # Define your hostname.
  # Do NOT enable iwd here. NetworkManager's default backend is wpa_supplicant,
  # and `networking.wireless.iwd.enable = true` (without also setting
  # networking.networkmanager.wifi.backend = "iwd") left BOTH wpa_supplicant and
  # iwd running on wlan0 at once. The redundant iwd periodically issued scans on
  # the shared radio, pulling it off-channel for a few seconds — measured as
  # recurring 5ms→150ms latency walls to the AP that Moonlight reports as
  # "frames dropped by your network connection". One supplicant only.
  # networking.wireless.iwd.enable = true;
  # Disable WiFi power-save. The MT7921 radio dozing between beacons injects
  # periodic latency spikes that wreck low-latency streaming (Moonlight) — the
  # hitching is bitrate-independent because it's latency, not bandwidth. The NM
  # option states intent, but this host uses the *iwd* backend (not
  # wpa_supplicant), and NM does not reliably push power-save down to the driver
  # there. So a dispatcher script hard-sets it off via `iw` on every
  # interface-up: backend-agnostic and re-applied across reconnects/roams.
  networking.networkmanager.wifi.powersave = false;
  networking.networkmanager.dispatcherScripts = [
    {
      type = "basic";
      source = pkgs.writeShellScript "wifi-powersave-off" ''
        # Match any wireless interface by sysfs, not a hardcoded name:
        # removing iwd let systemd rename wlan0 -> wlp3s0, which would have
        # silently broken a name-pinned check.
        if [ "$2" = "up" ] && [ -e "/sys/class/net/$1/wireless" ]; then
          ${pkgs.iw}/bin/iw dev "$1" set power_save off
        fi
      '';
    }
  ];

  # Game / dev-server ports (Expo 8081, 19000-19001; Minecraft 25565).
  networking.firewall.allowedTCPPorts = [8081 19000 19001 25565];
  networking.firewall.allowedUDPPorts = [8081 19000 19001 25565];

  environment.systemPackages = [
    pkgs.linuxKernel.packages.linux_6_15.cpupower
  ];

  # Physical Swap File: 16GB for heavy compilation/memory-intensive tasks
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024; # 16GB in MB
    }
  ];

  # TLP limits for this CPU. The generic TLP setup is in
  # modules/nixos/hardware/laptop-power.nix.
  services.tlp.settings = {
    CPU_SCALING_GOVERNOR_ON_AC = "performance";
    CPU_SCALING_GOVERNOR_ON_BAT = "powersave";

    CPU_SCALING_MIN_FREQ_ON_AC = 400000;
    CPU_SCALING_MAX_FREQ_ON_AC = 5263000;
    CPU_SCALING_MIN_FREQ_ON_BAT = 400000;
    CPU_SCALING_MAX_FREQ_ON_BAT = 1800000; # Cap at 1.8GHz on battery to save power

    # PLATFORM_PROFILE_ON_AC/_ON_BAT dropped 2026-08-27 -- they did fight, exactly
    # as the note here predicted. Every `tlp ac` re-asserted platform_profile,
    # asusd's watch_platform_profile fired in response, and asusd then failed to
    # set the governor (EPERM): 367 profile events and 119 errors in the 2h45m
    # before an unclean power-off. asusd owns platform_profile alone now, so a
    # manual `asusctl profile -P` also survives power-source changes.

    CPU_MIN_PERF_ON_AC = 0;
    CPU_MAX_PERF_ON_AC = 100;
    CPU_MIN_PERF_ON_BAT = 0;
    CPU_MAX_PERF_ON_BAT = 30;

    CPU_BOOST_ON_AC = 1;
    CPU_BOOST_ON_BAT = 0;

    # Battery charge thresholds managed by asusd (asusctl -c)
    # TLP's tlp-sleep.service overwrites the threshold on every
    # resume, conflicting with the user's runtime choice.
  };

  # USB-C PD charging is invisible to TLP on this machine.
  #
  # The GA403's ACPI AC object (ACAD, ACPI0003) only tracks the barrel jack, so
  # it reports online=0 while the laptop charges over USB-C PD. The ucsi-source
  # power supplies that *would* report the PD contract read all-zero too, because
  # the EC's UCSI interface times out (ucsi_acpi ... -110). TLP has no working
  # AC signal on the USB-C path and falls back to its _ON_BAT profile on mains,
  # pinning the CPU to 1.8 GHz / 30% perf / no boost and letting asusd drop the
  # package limit to 5 W.
  #
  # BAT1's own charge status is accurate on both power paths, so drive TLP from
  # that instead. Verify with `tlp-stat -s` (Mode should read "AC" while charging).
  systemd.services.tlp-power-source-sync = {
    description = "Sync TLP AC/battery mode with BAT1 charge status (USB-C PD workaround)";
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "tlp-power-source-sync" ''
        # Let TLP's own udev rule reach its (wrong) verdict first, then override.
        sleep 2
        status=$(cat /sys/class/power_supply/BAT1/status 2>/dev/null || echo Unknown)
        case "$status" in
          Charging | Full | "Not charging") mode=ac ;;
          Discharging) mode=bat ;;
          *) exit 0 ;;
        esac

        # Debounce. The udev rule below fires on every BAT1 "change" uevent, and the
        # kernel emits one per 1% capacity tick -- roughly every 45 s while charging,
        # 79 runs in 2h45m on 2026-08-27. Re-applying the same profile on each tick
        # is pure churn. TLP records the mode it last applied in /run/tlp/manual_mode
        # (0 = AC, 1 = battery); skip when it already matches. Reading TLP's own state
        # rather than our own bookkeeping means a reset elsewhere (`tlp auto` on
        # resume, say) still gets corrected on the next uevent.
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

  # Enable asusctl
  services.asusd = {
    enable = true;
    enableUserService = true;
  };
  services.supergfxd.enable = true;
  systemd.services.supergfxd.path = [pkgs.pciutils];

  # Ensure asusd starts on boot (fix missing WantedBy)
  systemd.services.asusd.wantedBy = ["multi-user.target"];

  # Allow passwordless battery charge limit toggle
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

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?
}
