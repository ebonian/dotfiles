# NixOS Dotfiles

NixOS + Hyprland for one or more machines, managed with flakes and home-manager.

| Host | Machine |
|---|---|
| `poon-nixos` | ASUS ROG Zephyrus G14 (GA403UV), AMD iGPU + RTX 4060 |

## Everyday commands

The repo ships a `justfile` (`just` is installed system-wide). Run `just` to list
the recipes.

```bash
just rebuild            # sudo nixos-rebuild switch --flake .#$(hostname)
just hypr dev           # try Hyprland / eww config edits live, no rebuild (see below)
just build              # build only, then show what would change
just check              # evaluate every host without building
just update             # list the inputs by update tier
just update <input>     # update one input, e.g. just update nixpkgs-unstable
just pin <input> <sha>  # re-pin a per-app input to a nixpkgs commit
just fmt                # format all Nix files with alejandra
just clean              # pick old builds to delete (arrows + space) or wipe all old ones
```

## Layout

```
flake.nix                 inputs (grouped by update tier) + one mkHost line per machine
lib/mkHost.nix            builds a machine: core + user + hosts/<name> + home-manager
overlays/default.nix      every pinned nixpkgs input as pkgs.pinned.<name>; local packages
pkgs/                     packages not in nixpkgs (helium)
users/poon/
  nixos.nix               account, groups
  home.nix                identity: git, ssh config, gpg-agent, EDITOR
hosts/poon-nixos/
  default.nix             machine-only system settings + which shared groups it uses
  hardware-configuration.nix
  home.nix                which home-manager groups it uses
  hyprland.lua            machine-only Hyprland settings (-> ~/.config/hypr/host.lua)
  monitors.lua            reference copy; nwg-displays owns the live one
modules/nixos/
  core/                   every machine: nix, locale, fonts, networking, tailscale,
                          base programs, zsh, performance
  desktop/                Hyprland, SDDM, audio, keyring, theme, automount, appimage
  dev/                    rootless docker, arduino udev, iPhone (usbmuxd)
  hardware/               opt-in: amd-cpu, laptop-power, nvidia-prime, bluetooth
modules/home/
  core/                   every machine: zsh, tmux, fastfetch, CLI tools
  desktop/                hyprland (Lua config), eww (top islands with session / sound / Wi-Fi panels, corners), hyprlock, dunst, tofi, ghostty, clipboard bridge
  browsers/               brave, firefox, helium
  dev/                    languages, AI agents, editors, dev tools
  apps/                   communication, productivity, media, remote, games
scripts/                  clean.sh (`just clean`), hypr.sh (`just hypr`)
```

Every machine gets `modules/nixos/core`, `modules/home/core` and the user's
files automatically. Everything else is opt-in per host. Each group folder's
`default.nix` imports the whole group, but a host can also import a single file.

## Package sources: what updates how often

Each nixpkgs input is imported once in `overlays/default.nix`. Modules use it
as `pkgs.pinned.<name>.<package>`, e.g. `pkgs.pinned.claude.claude-code`.

| Tier | Input | What comes from it | How to update | How often |
|---|---|---|---|---|
| Base OS | `nixpkgs` (nixos-25.05), `home-manager` (release-25.05) | the system, services, most packages | change both branches together, then `just update nixpkgs` and `just update home-manager` | once per NixOS release |
| Rolling | `nixpkgs-unstable` → `pkgs.pinned.unstable` | tailscale, rust, uv, postgres, legcord, jdk25, ... | `just update nixpkgs-unstable` | about monthly |
| Grouped tracks | `nixpkgs-dev` → `pkgs.pinned.dev`, `nixpkgs-productivity` → `pkgs.pinned.productivity`, `nixpkgs-desktop` → `pkgs.pinned.desktop` | opencode, cursor, antigravity, bun, gh, dbeaver, ... / obsidian / eww, nwg-displays | `just update nixpkgs-dev` | when something in the group needs it (desktop: with a Hyprland release) |
| Per-app pins | `nixpkgs-claude`, `nixpkgs-codex`, `nixpkgs-brave`, `nixpkgs-editors` → `pkgs.pinned.{claude,codex,brave,editors}` | claude-code + t3code + herdr / codex / brave / vscodium + zed | `just pin <input> <commit>` (see below) | often, one app at a time |
| Upstream flakes | `hyprland`, `hyprpaper` (release tags) | the compositor and wallpaper daemon (binaries from hyprland.cachix.org) | change the tag in `flake.nix`, then `just update hyprland` | per Hyprland release |
| Self-packaged | `pkgs/helium.nix` | Helium browser | bump `version` + `hash` (instructions in the file) | per upstream release |

### Bumping a per-app pin

Per-app inputs are pinned to the exact nixpkgs commit that bumped the app,
so updating one moves nothing else:

1. Find the nixpkgs PR that bumped the package (e.g. `claude-code: 2.1.351 -> 2.1.352`)
   and take its **merge commit**.
2. `just pin nixpkgs-claude <merge-commit>`
3. Update the version comment above the input in `flake.nix`.
4. `just rebuild`

### Adding a new pinned source

1. Add `nixpkgs-<name>.url = ...;` under the right tier in `flake.nix`.
2. Add `<name> = pin inputs.nixpkgs-<name>;` in `overlays/default.nix`.
3. Use `pkgs.pinned.<name>.<package>` in a module.

## Hyprland config

Hyprland 0.57+ reads only Lua (`hyprland.lua`); the old `.conf` format is gone.
The entry point `modules/home/desktop/hyprland/hyprland.lua` requires
`configs/*.lua`, then nwg-displays' `monitors.lua`/`workspaces.lua`, then the
host's `host.lua` last. Check edits before logging in with Hyprland's own
validator:

```bash
Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
```

### Trying edits without a rebuild

```bash
just hypr dev      # ~/.config/hypr and ~/.config/eww read the repo's files: every save reloads Hyprland
just hypr reload   # reload Hyprland and eww (eww doesn't notice saves on its own)
just hypr          # status: mode, edited files, config errors
just hypr revert   # throw away uncommitted Hyprland / eww edits (asks first)
just hypr off      # back to the built config; your repo edits are kept
just rebuild       # make the edits permanent (leaves live mode first)
```

Live mode covers `modules/home/desktop/hyprland/{hyprland.lua,configs,scripts,hyprpaper.conf}`
`hosts/<host>/hyprland.lua` and the eww files in `modules/home/desktop/eww/`
(the top islands and screen corners). A mistake in one file shows Hyprland's red
error bar and that file's settings fall back to defaults until it's fixed or
reverted; the other files stay loaded. New files need `git add` before a
rebuild sees them. `hyprpaper.conf` is only read when hyprpaper starts.

### Patches

Hyprland is built with two small local patches in
`modules/nixos/desktop/hyprland-patches/`. One clips a sliding workspace to
the screen, so the scrolling layout's off-screen windows don't cross the
neighbouring workspace. The other stops the scratchpad from fading. Because
of them Hyprland compiles locally, not from the binary cache, and every
Hyprland bump has to check they still apply (and are still needed).

Option reference: https://wiki.hypr.land/configuring/ (Lua API stubs for an
editor live in `/run/current-system/sw/share/hypr/stubs/`).

## Adding a machine

1. Install NixOS on it and copy its `/etc/nixos/hardware-configuration.nix` to
   `hosts/<name>/hardware-configuration.nix`.
2. Write `hosts/<name>/default.nix`: import `./hardware-configuration.nix`,
   then the groups the machine needs (`../../modules/nixos/desktop`,
   `../../modules/nixos/hardware/nvidia-prime.nix`, ...). Add bootloader,
   `networking.hostName` and `system.stateVersion`.
3. Optionally write `hosts/<name>/home.nix` to import home groups
   (`../../modules/home/desktop`, `../../modules/home/dev`, ...) and
   `hosts/<name>/hyprland.lua` for machine-only Hyprland settings (link it to
   `~/.config/hypr/host.lua`, as `hosts/poon-nixos/home.nix` does).
4. Add `<name> = mkHost {hostname = "<name>";};` to `nixosConfigurations` in `flake.nix`.
5. `git add` the new files (flakes only see tracked files), then on that machine:
   `sudo nixos-rebuild switch --flake .#<name>`.

Things that are still machine-specific when you get there:
`modules/home/desktop/hyprland/scripts/brightness.sh` pins the `amdgpu_bl*`
backlight, and `nix.settings.cores` defaults to 6 (override it per host).
