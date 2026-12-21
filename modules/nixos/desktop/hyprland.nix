{
  # The package comes from the Hyprland flake (inputs.hyprland.nixosModules
  # .default, added in lib/mkHost.nix), pinned to a release tag in flake.nix.
  programs.hyprland = {
    enable = true;
  };

  # Prebuilt Hyprland flake binaries, so a Hyprland bump downloads instead of
  # compiling. `extra-*` appends to the defaults instead of replacing them
  # (setting trusted-public-keys directly would drop cache.nixos.org's key).
  nix.settings = {
    extra-substituters = ["https://hyprland.cachix.org"];
    extra-trusted-public-keys = ["hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="];
  };

  # Do NOT point hardware.graphics.package at Hyprland's (newer) nixpkgs mesa,
  # even though the Hyprland wiki suggests it against "mesa mismatch" lag.
  # /run/opengl-driver is loaded into every GL/EGL/GBM program, and mesa
  # 26.x's libgallium needs GLIBC_2.43, while everything from the 25.05 base
  # (Xwayland, kitty, ...) runs on glibc 2.40 -> the driver fails to load and
  # those programs lose GPU acceleration. Keep the base mesa: newer programs
  # (Hyprland) load older drivers fine; the reverse is what breaks.

  # Environments
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
