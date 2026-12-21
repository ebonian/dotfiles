{
  inputs,
  pkgs,
  ...
}: {
  # The package comes from the Hyprland flake (inputs.hyprland.nixosModules
  # .default, added in lib/mkHost.nix), pinned to a release tag in flake.nix,
  # with our own patches on top (hyprland-patches/):
  #   workspace-slide-clip.patch       clip windows of a sliding workspace to
  #                                    its screen area, so the scrolling
  #                                    layout's off-screen windows don't slide
  #                                    across the neighbouring workspace
  #   special-workspace-no-fade.patch  the scratchpad slides without fading
  # Patching means no prebuilt binary: Hyprland compiles locally whenever it
  # or a patch changes. On every Hyprland bump, re-check that the patches
  # still apply and are still needed.
  programs.hyprland = {
    enable = true;
    package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./hyprland-patches/workspace-slide-clip.patch
          ./hyprland-patches/special-workspace-no-fade.patch
        ];
    });
  };

  # Prebuilt Hyprland flake binaries (used by everything Hyprland-related we
  # don't patch, e.g. the portal). `extra-*` appends to the defaults instead of replacing them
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

  # hyprlock (the islands' session panel → Lock) checks the password through
  # PAM; without its own service NixOS falls back to "other", which denies
  # everything, and the screen could never be unlocked.
  security.pam.services.hyprlock = {};

  # Environments
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
