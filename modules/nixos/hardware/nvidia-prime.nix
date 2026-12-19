# NVIDIA dGPU in a hybrid laptop: proprietary driver with PRIME offload, so the
# iGPU keeps rendering and the dGPU runtime-suspends when idle.
#
# The host must set hardware.nvidia.prime.{amdgpuBusId,intelBusId} and
# nvidiaBusId (from `lspci`); `open` defaults to the open kernel module, which
# needs Turing (RTX 20) or newer.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # nvidia-sleep.sh minus its `chvt 63` VT switching; see the override below.
  nvidiaSleepNoVT = state: "${pkgs.writeShellScript "nvidia-${state}-novt" ''
    [ -f /proc/driver/nvidia/suspend ] || exit 0
    echo ${state} > /proc/driver/nvidia/suspend
  ''}";
in {
  services.xserver.videoDrivers = ["nvidia"];
  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.stable;
    open = lib.mkDefault true; # Ada (RTX 40) is supported by the open kernel module
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = true;
    nvidiaSettings = false;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true; # `nvidia-offload <cmd>`
    };
  };

  # Lid-open resume sometimes landed on a blank text console (only the
  # suspend-time ACPI GPP7.CADR lines on it) with Hyprland unreachable, and
  # the only way out was the power button. Cause: NVIDIA's nvidia-sleep.sh
  # does `fgconsole` + `chvt 63` before suspend and `chvt <saved>` after
  # resume; when the switch back to Hyprland's VT doesn't take, you're left
  # staring at VT 63. That VT dance exists so Xorg *on the NVIDIA GPU* drops
  # the card -- here the desktop is Wayland on the AMD iGPU, so it's pure
  # risk. Keep the procfs suspend/resume writes (that's what preserves dGPU
  # VRAM under NVreg_PreserveVideoMemoryAllocations=1), skip the chvt.
  systemd.services.nvidia-suspend.serviceConfig.ExecStart = lib.mkForce (nvidiaSleepNoVT "suspend");
  systemd.services.nvidia-hibernate.serviceConfig.ExecStart = lib.mkForce (nvidiaSleepNoVT "hibernate");
  systemd.services.nvidia-resume.serviceConfig.ExecStart = lib.mkForce (nvidiaSleepNoVT "resume");
}
