{
  inputs,
  pkgs,
  ...
}: {
  # Patched, so Hyprland builds locally. On every Hyprland bump, re-check that
  # each patch still applies and is still needed.
  programs.hyprland = {
    enable = true;
    package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./hyprland-patches/workspace-slide-clip.patch
          ./hyprland-patches/special-workspace-no-fade.patch
          ./hyprland-patches/workspace-carousel.patch
          ./hyprland-patches/window-slide-behind.patch
          ./hyprland-patches/bar-slide-pin.patch
          ./hyprland-patches/scrolling-offset-clamp.patch
          ./hyprland-patches/layer-fullscreen-slide.patch
          ./hyprland-patches/layer-exclusive-on-map.patch
        ];
    });
  };

  # For the unpatched parts (e.g. the portal). `extra-*` keeps cache.nixos.org's key.
  nix.settings = {
    extra-substituters = ["https://hyprland.cachix.org"];
    extra-trusted-public-keys = ["hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="];
  };

  # Do NOT set hardware.graphics.package to Hyprland's newer mesa (as the wiki
  # suggests): it needs a newer glibc, so 25.05 programs lose GPU acceleration.

  # Without its own PAM service hyprlock falls back to "other", which denies everything.
  security.pam.services.hyprlock = {};

  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
