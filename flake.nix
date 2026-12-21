{
  description = "Poon's NixOS machines";

  # Inputs are grouped by how often they move. Each nixpkgs input is exposed
  # to modules once, as pkgs.pinned.<name> (see overlays/default.nix). The
  # README has the same table with the exact update commands.
  inputs = {
    # ── Base OS: changes once per NixOS release ─────────────────────────────
    # Upgrade = change both branches together, then
    # `nix flake update nixpkgs home-manager`.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── Rolling: general tools newer than the base (pkgs.pinned.unstable) ───
    # `just update nixpkgs-unstable`, roughly monthly.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # ── Grouped tracks: app groups that move together ───────────────────────
    # Follow nixos-unstable but lock separately, so bumping one group drags
    # nothing else along. `just update nixpkgs-dev` / `nixpkgs-productivity`.
    nixpkgs-dev.url = "github:nixos/nixpkgs/nixos-unstable"; # opencode, cursor, antigravity, bun, gh, dbeaver, ...
    nixpkgs-productivity.url = "github:nixos/nixpkgs/nixos-unstable"; # obsidian
    # Desktop tools that talk to Hyprland and have to keep up with its
    # releases: eww (the top islands; newer than the base's 0.6.0),
    # nwg-displays (>= 0.4 writes monitors.lua). Bump alongside a Hyprland
    # release.
    nixpkgs-desktop.url = "github:nixos/nixpkgs/nixos-unstable";

    # ── Per-app pins: fast movers, bumped one at a time ─────────────────────
    # Each is pinned to the exact nixpkgs commit that bumped the app (the
    # merge commit of its PR). To update: put the new commit here, then
    # `nix flake update <input>`.

    # claude-code 2.1.352, t3code 0.1.8, herdr 0.9.5. Merge of the claude-code
    # bump (NixOS/nixpkgs#604080); also carries the later t3code telemetry
    # opt-out (#592653) / nixpkgs cloudflared (#587795) and herdr python3
    # PATH (#599873) fixes. t3code's Electron app name is "t3code" (#575686),
    # which re-keys safeStorage. Keeps the node-pty libstdc++ fix (#569702).
    nixpkgs-claude.url = "github:nixos/nixpkgs/1dfa8f5582c87f776364d14b60a822189de0360a";
    # codex 0.166.0 (merge of NixOS/nixpkgs#580752). Split out of nixpkgs-dev
    # for the same reason as nixpkgs-editors: bump codex on its own.
    nixpkgs-codex.url = "github:nixos/nixpkgs/f005e89c62245fbe2d60889d88e08db5edff74d0";
    # brave 1.101.67 (merge of NixOS/nixpkgs#604470). Pinned to the bump
    # commit, like nixpkgs-claude, so updating Brave moves nothing else.
    nixpkgs-brave.url = "github:nixos/nixpkgs/ee95f6f5bcf16c116b5edc783447751d36da4c13";
    # Pinned to the commit carrying vscodium 1.126.04524 / zed-editor 1.14.2.
    # Kept separate from nixpkgs-dev so bumping the editors doesn't drag the
    # whole dev toolchain (codex, opencode, cursor, bun, gh, ...) along.
    nixpkgs-editors.url = "github:nixos/nixpkgs/0e251e24a4f24e036a084b6b4b2d2491af4167f4";

    # ── Upstream flakes: straight from the project ──────────────────────────
    # Pinned to release tags, not the development branch. To move to a new
    # release, change the tag here, then `just update hyprland` (or hyprpaper).
    # Prebuilt binaries come from hyprland.cachix.org
    # (modules/nixos/desktop/hyprland.nix).
    # 0.57+ reads only Lua config (hyprland.lua); .conf support is gone.
    # Hyprland is PATCHED (modules/nixos/desktop/hyprland-patches/): on every
    # bump, check the patches still apply and are still needed.
    hyprland.url = "github:hyprwm/Hyprland/v0.57.2";
    hyprpaper.url = "github:hyprwm/hyprpaper/v0.8.5";
  };

  outputs = inputs: let
    mkHost = import ./lib/mkHost.nix {inherit inputs;};
  in {
    # One line per machine; the machine itself lives in hosts/<name>/.
    nixosConfigurations = {
      poon-nixos = mkHost {hostname = "poon-nixos";};
    };
  };
}
