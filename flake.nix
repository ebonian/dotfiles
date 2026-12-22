{
  description = "Poon's NixOS machines";

  # Each nixpkgs input is exposed as pkgs.pinned.<name> (overlays/default.nix).
  inputs = {
    # ── Base OS: changes once per NixOS release ─────────────────────────────
    # Upgrade both branches together.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── Rolling: general tools newer than the base (pkgs.pinned.unstable) ───
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # ── Grouped tracks: app groups that move together ───────────────────────
    # Locked separately so bumping one group drags nothing else along.
    nixpkgs-dev.url = "github:nixos/nixpkgs/nixos-unstable"; # opencode, cursor, antigravity, bun, gh, dbeaver, ...
    nixpkgs-productivity.url = "github:nixos/nixpkgs/nixos-unstable"; # obsidian
    # Tools that track Hyprland releases (eww, nwg-displays); bump alongside Hyprland.
    nixpkgs-desktop.url = "github:nixos/nixpkgs/nixos-unstable";

    # ── Per-app pins: fast movers, bumped one at a time ─────────────────────
    # Each pinned to the nixpkgs merge commit that bumped the app, so it updates alone.
    # Update: put the new commit here, then `nix flake update <input>`.

    # claude-code 2.1.352, t3code 0.1.8, herdr 0.9.5 (NixOS/nixpkgs#604080).
    # A t3code app-name change re-keys its safeStorage (#575686).
    nixpkgs-claude.url = "github:nixos/nixpkgs/1dfa8f5582c87f776364d14b60a822189de0360a";
    # codex 0.166.0 (NixOS/nixpkgs#580752).
    nixpkgs-codex.url = "github:nixos/nixpkgs/f005e89c62245fbe2d60889d88e08db5edff74d0";
    # brave 1.101.67 (NixOS/nixpkgs#604470).
    nixpkgs-brave.url = "github:nixos/nixpkgs/ee95f6f5bcf16c116b5edc783447751d36da4c13";
    # vscodium 1.126.04524 / zed-editor 1.14.2.
    nixpkgs-editors.url = "github:nixos/nixpkgs/0e251e24a4f24e036a084b6b4b2d2491af4167f4";

    # ── Upstream flakes: straight from the project ──────────────────────────
    # Pinned to release tags; binaries come from hyprland.cachix.org. 0.57+ is Lua-only config.
    # Hyprland is PATCHED (modules/nixos/desktop/hyprland-patches/): re-check them on every bump.
    hyprland.url = "github:hyprwm/Hyprland/v0.57.2";
    hyprpaper.url = "github:hyprwm/hyprpaper/v0.8.5";
  };

  outputs = inputs: let
    mkHost = import ./lib/mkHost.nix {inherit inputs;};
  in {
    nixosConfigurations = {
      poon-nixos = mkHost {hostname = "poon-nixos";};
    };
  };
}
