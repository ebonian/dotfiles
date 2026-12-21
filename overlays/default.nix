# One place that turns every separately-pinned nixpkgs input into a package
# set. Modules use `pkgs.pinned.<source>.<package>`, e.g.
# `pkgs.pinned.claude.claude-code`, and never `import inputs.nixpkgs-* {...}`
# themselves.
#
# The sets live under `pinned` on purpose: `pkgs.brave` and `pkgs.codex` are
# real nixpkgs packages, and with home-manager.useGlobalPkgs a bare
# `brave = <package set>` here would silently shadow them for the whole system.
#
# Which input moves how often is documented in flake.nix and the README.
{inputs}: final: _prev: let
  pin = input:
    import input {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
in {
  pinned = {
    unstable = pin inputs.nixpkgs-unstable;
    dev = pin inputs.nixpkgs-dev;
    productivity = pin inputs.nixpkgs-productivity;
    desktop = pin inputs.nixpkgs-desktop;
    claude = pin inputs.nixpkgs-claude;
    codex = pin inputs.nixpkgs-codex;
    brave = pin inputs.nixpkgs-brave;
    editors = pin inputs.nixpkgs-editors;
  };

  # Packaged here because nixpkgs doesn't have them.
  helium = final.callPackage ../pkgs/helium.nix {};
  # Tauri app; built from the desktop pin for its newer Rust toolchain.
  laab = final.pinned.desktop.callPackage ../pkgs/laab/package.nix {};
}
