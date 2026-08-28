{pkgs, ...}: {
  # Nix
  nix.settings.experimental-features = ["nix-command" "flakes"];
  nix.settings.substituters = ["https://cache.nixos.org" "https://ros.cachix.org"];
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.allowUnsupportedSystem = true;

  # Set your time zone.
  time.timeZone = "Asia/Bangkok";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  fonts = {
    packages = with pkgs; [
      # Standard Xorg fonts for VNC Viewer
      xorg.fontadobe100dpi
      xorg.fontadobe75dpi
      xorg.fontbh100dpi
      xorg.fontbh75dpi
      xorg.fontmiscmisc

      dejavu_fonts

      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-emoji
      fira-code
      fira
      ibm-plex
      jetbrains-mono
      fira-code-symbols
      powerline-fonts
      pkgs.nerd-fonts.caskaydia-cove
    ];

    fontconfig = {
      defaultFonts = {
        serif = ["Noto Sans Thai"];
        sansSerif = ["Noto Sans Thai"];
        monospace = ["CaskaydiaCove Nerd Font"];
      };
    };

    fontDir.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.poon = {
    isNormalUser = true;
    description = "Poon";
    extraGroups = ["networkmanager" "wheel" "docker" "plugdev" "dialout"];
    initialPassword = "password";
  };
  users.extraUsers.poon.extraGroups = ["audio"];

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

  # SDDM Theme
  environment.systemPackages = [
    (
      pkgs.catppuccin-sddm.override {
        flavor = "mocha";
        font = "Noto Sans";
        fontSize = "9";
      }
    )
  ];

  # Enable SDDM
  services.displayManager.sddm = {
    enable = true;
    theme = "where_is_my_sddm_theme";
    package = pkgs.kdePackages.sddm;
  };

  # Drive Mounting
  services.devmon.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;

  # Enable xserver
  services.xserver.enable = true;

  #  Configure keymap in X11
  services.xserver.xkb = {
    layout = "us,th";
    variant = ",";
    options = "grp:alt_shift_toggle";
  };

  # Power Management
  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
    settings = {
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

  # Battery Optimization
  powerManagement.powertop.enable = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.upower.enable = true;

  # Enable sound
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true; # if not already enabled
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment the following
    #jack.enable = true;
  };

  # Qt
  qt = {
    enable = true;
    platformTheme = "gnome";
    style = "adwaita-dark";
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };
}
