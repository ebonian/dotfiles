# Day-to-day commands for this flake. Run `just` to list them.

host := `hostname`

default:
    @just --list

# Build and switch to this machine's configuration (leaves Hyprland live mode first)
rebuild:
    #!/usr/bin/env bash
    set -uo pipefail
    bash scripts/hypr.sh off --no-reload
    sudo nixos-rebuild switch --flake .#{{host}}; rc=$?
    bash scripts/hypr.sh reload
    exit $rc

# Try Hyprland config edits without rebuilding: dev (live from repo) | off | revert | status
hypr cmd="status":
    @bash scripts/hypr.sh {{cmd}}

# Build without switching, then list what would change against the running system
build:
    nixos-rebuild build --flake .#{{host}}
    nix store diff-closures /run/current-system ./result

# Update one flake input; with no argument, list the inputs by update tier
update input="":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "{{input}}" ]; then
        sed -n '/^  inputs = {/,/^  };/p' flake.nix | grep -E '# ──|^\s+[a-z-]+\.url|^\s+url'
        echo
        echo "usage: just update <input>     e.g. just update nixpkgs-unstable"
        echo "(per-app pins move with 'just pin <input> <commit>' instead)"
        exit 0
    fi
    nix flake update {{input}}

# Re-pin a per-app input (nixpkgs-claude/-codex/-brave/-editors) to a nixpkgs commit
pin input commit:
    #!/usr/bin/env bash
    set -euo pipefail
    grep -qE '^\s*{{input}}\.url = "github:nixos/nixpkgs/[0-9a-f]{40}";' flake.nix \
        || { echo "{{input}} is not a commit-pinned input in flake.nix"; exit 1; }
    sed -i -E 's|^(\s*{{input}}\.url = "github:nixos/nixpkgs/)[0-9a-f]{40}(";)|\1{{commit}}\2|' flake.nix
    nix flake update {{input}}
    echo "Now update the version comment above {{input}} in flake.nix."

# Evaluate every host without building (quick sanity check after edits)
check:
    nix flake check --no-build

# Format all Nix files
fmt:
    alejandra --quiet .

# Pick old builds to delete (arrows + space), or wipe everything old; then GC + refresh boot menu
clean:
    bash scripts/clean.sh
