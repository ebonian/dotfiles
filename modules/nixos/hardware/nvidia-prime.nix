# The host must set hardware.nvidia.prime.{amdgpuBusId,intelBusId} and nvidiaBusId.
# `open` (the default) needs Turing (RTX 20) or newer.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # nvidia-sleep.sh without its `chvt 63`; see below.
  nvidiaSleepNoVT = state: "${pkgs.writeShellScript "nvidia-${state}-novt" ''
    [ -f /proc/driver/nvidia/suspend ] || exit 0
    echo ${state} > /proc/driver/nvidia/suspend
  ''}";
in {
  services.xserver.videoDrivers = ["nvidia"];
  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.stable;
    open = lib.mkDefault true;
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = true;
    nvidiaSettings = false;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true; # `nvidia-offload <cmd>`
    };
  };

  # Resume could get stuck on VT 63 when nvidia-sleep.sh's chvt back failed; the VT
  # switch is only needed for Xorg on the NVIDIA GPU. The procfs writes keep VRAM.
  # Freezing user sessions before sleep hangs suspend: Hyprland holds /dev/nvidia*
  # open and can't be frozen after nvidia-suspend (NVIDIA's documented workaround).
  systemd.services =
    lib.genAttrs [
      "systemd-suspend"
      "systemd-hibernate"
      "systemd-hybrid-sleep"
      "systemd-suspend-then-hibernate"
    ] (_: {environment.SYSTEMD_SLEEP_FREEZE_USER_SESSIONS = "false";})
    // {
      nvidia-suspend.serviceConfig.ExecStart = lib.mkForce (nvidiaSleepNoVT "suspend");
      nvidia-hibernate.serviceConfig.ExecStart = lib.mkForce (nvidiaSleepNoVT "hibernate");
      nvidia-resume.serviceConfig.ExecStart = lib.mkForce (nvidiaSleepNoVT "resume");
    };
}
