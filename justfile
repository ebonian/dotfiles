# Day-to-day commands for this flake. Run `just` to list them.

host := `hostname`

default:
    @just --list

# Build and switch (leaves Hyprland live mode first)
rebuild:
    #!/usr/bin/env bash
    set -uo pipefail
    bash scripts/hypr.sh off --no-reload
    sudo nixos-rebuild switch --flake .#{{host}}; rc=$?
    bash scripts/hypr.sh reload
    exit $rc

# Live Hyprland/eww edits: dev | off | revert | status | reload
hypr cmd="status":
    @bash scripts/hypr.sh {{cmd}}

# Build without switching and diff against the running system
build:
    nixos-rebuild build --flake .#{{host}}
    nix store diff-closures /run/current-system ./result

# Update one flake input; no argument lists them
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

# Evaluate every host without building
check:
    nix flake check --no-build

# Format all Nix files
fmt:
    alejandra --quiet .

# Delete old builds interactively, then GC
clean:
    bash scripts/clean.sh
