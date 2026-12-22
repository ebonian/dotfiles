{pkgs, ...}: let
  # Serves this machine's clipboard on loopback so SSH remotes (via RemoteForward)
  # can answer Claude Code's xclip image pastes with it.
  port = 47777;

  # carries the RemoteForward; keep in sync with home.activation.sshConfig in users/poon/home.nix
  forwardHost = "poon-pc-wsl";

  handler = pkgs.writeShellScript "clipboard-bridge-handler" ''
    set -u
    # wl-paste execs `cat` for data, and PATH is nearly empty this early (before the
    # session imports its environment)
    export PATH=${pkgs.wl-clipboard}/bin:${pkgs.coreutils}/bin:$PATH

    # WAYLAND_DISPLAY may not be exported yet when socat starts: resolve per connection
    if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
      for sock in "$XDG_RUNTIME_DIR"/wayland-*; do
        [ -S "$sock" ] || continue
        WAYLAND_DISPLAY=''${sock##*/}
        export WAYLAND_DISPLAY
        break
      done
    fi

    # one request line per connection
    IFS= read -r req || exit 1
    req=''${req%$'\r'}

    case "$req" in
      TARGETS) exec wl-paste --list-types ;;
      text) exec wl-paste --no-newline ;;
      primary) exec wl-paste --primary --no-newline ;;
      image/*) exec wl-paste --type "$req" ;;
      *) exit 1 ;;
    esac
  '';

  # Re-binds a forward refused on reconnect (old session still held the port); with
  # ControlMaster every later session reuses that broken master. Also in PATH.
  repair = pkgs.writeShellScriptBin "clipboard-forward-repair" ''
    set -u

    # must be the ssh that opened the master, or "multiplexing protocol mismatch"
    ssh=/run/current-system/sw/bin/ssh
    host=${forwardHost}
    fwd=127.0.0.1:${toString port}:127.0.0.1:${toString port}

    # never dial out: no master means nothing to repair, and auth could block
    "$ssh" -O check "$host" >/dev/null 2>&1 || exit 0

    if "$ssh" -o BatchMode=yes "$host" \
        "ss -ltn 2>/dev/null | grep -q '127.0.0.1:${toString port}'" 2>/dev/null; then
      exit 0
    fi

    # a refused forward stays registered; cancel it or the re-add is a no-op
    "$ssh" -O cancel -R "$fwd" "$host" >/dev/null 2>&1
    "$ssh" -O forward -R "$fwd" "$host" >/dev/null 2>&1
  '';
in {
  home.packages = [repair];

  systemd.user.services.clipboard-bridge = {
    Unit = {
      Description = "Serve the local clipboard to SSH remotes on 127.0.0.1:${toString port}";
      After = ["graphical-session.target"];
    };

    Service = {
      ExecStart = "${pkgs.socat}/bin/socat TCP-LISTEN:${toString port},bind=127.0.0.1,reuseaddr,fork EXEC:${handler}";
      Restart = "always";
      RestartSec = 2;
    };

    Install.WantedBy = ["default.target"];
  };

  systemd.user.services.clipboard-forward-repair = {
    Unit.Description = "Re-establish the clipboard RemoteForward on a live SSH master";

    Service = {
      Type = "oneshot";
      ExecStart = "${repair}/bin/clipboard-forward-repair";
      # don't hang on a wedged master; the next tick retries
      TimeoutStartSec = "30s";
    };
  };

  systemd.user.timers.clipboard-forward-repair = {
    Unit.Description = "Check the clipboard RemoteForward every couple of minutes";

    Timer = {
      OnBootSec = "2min";
      OnUnitActiveSec = "2min";
      AccuracySec = "30s";
    };

    Install.WantedBy = ["timers.target"];
  };

  # remote-side shim; install command in its header
  home.file.".local/share/clipboard-bridge/xclip" = {
    source = ./clipboard-bridge/xclip;
    executable = true;
  };
}
