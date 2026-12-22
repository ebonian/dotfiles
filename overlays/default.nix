# Every pinned nixpkgs input as pkgs.pinned.<name>. Kept under `pinned` so sets named
# `brave`/`codex` don't shadow the real packages (useGlobalPkgs).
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
  # Built from the desktop pin for its newer Rust.
  laab = final.pinned.desktop.callPackage ../pkgs/laab/package.nix {};
}
