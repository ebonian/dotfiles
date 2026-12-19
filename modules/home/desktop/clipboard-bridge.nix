{pkgs, ...}: let
  # Claude Code pastes images by shelling out to `xclip`/`wl-paste` on whichever
  # host it runs on. In an SSH session that is the remote box, whose clipboard is
  # not the one you screenshotted into. This service exposes *this* machine's
  # clipboard on a loopback port; remotes reach it through a `RemoteForward`
  # declared per-host in ~/.ssh/config, and answer their own xclip calls with it.
  port = 47777;

  # The host whose ~/.ssh/config block carries the RemoteForward. Keep in sync
  # with home.activation.sshConfig in users/poon/home.nix.
  forwardHost = "poon-pc-wsl";

  handler = pkgs.writeShellScript "clipboard-bridge-handler" ''
    set -u
    # coreutils is not optional: wl-paste streams clipboard *data* by exec'ing
    # `cat`, so without it every --type request returns 0 bytes while TARGETS
    # still works. This unit starts at default.target, i.e. before the graphical
    # session imports its environment into the systemd user manager, so PATH is
    # inherited as nothing but systemd's own bin dir.
    export PATH=${pkgs.wl-clipboard}/bin:${pkgs.coreutils}/bin:$PATH

    # socat may start us before the compositor exports WAYLAND_DISPLAY, so
    # resolve the socket per connection rather than once at service start.
    if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
      for sock in "$XDG_RUNTIME_DIR"/wayland-*; do
        [ -S "$sock" ] || continue
        WAYLAND_DISPLAY=''${sock##*/}
        export WAYLAND_DISPLAY
        break
      done
    fi

    # One request per connection: a single line naming what the caller wants.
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

  # Repairs a reverse forward that never bound.
  #
  # The failure this undoes: when an SSH connection drops, the remote sshd keeps
  # port 47777 held for a while by the session that is still being reaped. A
  # reconnect inside that window asks for the same forward, the bind is refused,
  # and ssh treats that as a *warning* rather than a fatal error. Because every
  # host here is `ControlMaster auto`, the half-broken connection then becomes
  # the master that all later sessions multiplex into -- including every one
  # lazyssh opens, since it just shells out to `ssh poon-wsl`. Reconnecting can
  # never fix it: reconnecting is what reuses the poisoned master. It clears
  # only when the master itself dies, which may be hours later.
  #
  # Also installed into PATH, so it can be run by hand.
  repair = pkgs.writeShellScriptBin "clipboard-forward-repair" ''
    set -u

    # Must be the same ssh that opened the master. A control socket only speaks
    # to a matching client, so do NOT swap in a separately-versioned openssh
    # from nixpkgs here -- that earns a "multiplexing protocol mismatch".
    ssh=/run/current-system/sw/bin/ssh
    host=${forwardHost}
    fwd=127.0.0.1:${toString port}:127.0.0.1:${toString port}

    # Never dial out on our own. With no live master there is no session to
    # repair, and connecting from a background unit could block on auth.
    "$ssh" -O check "$host" >/dev/null 2>&1 || exit 0

    # Probe through the master, so what gets tested is the actual forward.
    if "$ssh" -o BatchMode=yes "$host" \
        "ss -ltn 2>/dev/null | grep -q '127.0.0.1:${toString port}'" 2>/dev/null; then
      exit 0
    fi

    # A forward whose bind was refused stays *registered* in the master, so a
    # bare re-add is silently treated as a duplicate and does nothing. Dropping
    # the stale registration first is what makes the re-add actually bind.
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
      # A wedged master would otherwise hang the probe until ServerAlive gives
      # up; drop it instead and let the next tick retry.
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

  # Payload for the remote side -- copy to ~/bin/xclip on any host you want to
  # paste images into. See the header of the script for the install command.
  home.file.".local/share/clipboard-bridge/xclip" = {
    source = ./clipboard-bridge/xclip;
    executable = true;
  };
}
