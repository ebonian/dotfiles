{pkgs, ...}: {
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;

    # pasta's DNS forwarder goes stale (SERVFAIL) after the laptop roams networks;
    # forward to a public resolver instead.
    daemon.settings.dns = ["1.1.1.1" "1.0.0.1"];
  };

  # pasta instead of slirp4netns: copes better with roaming and suspend/resume.
  systemd.user.services.docker = {
    path = [pkgs.passt];
    environment = {
      DOCKERD_ROOTLESS_ROOTLESSKIT_NET = "pasta";
      # pasta doesn't work with the default "builtin" port driver.
      DOCKERD_ROOTLESS_ROOTLESSKIT_PORT_DRIVER = "implicit";
    };
  };

  # Rootless dockerd adds the RELATED,ESTABLISHED return rule only for docker0, so
  # containers on user-defined (compose) networks get no egress. Compose resets the
  # FORWARD policy, so the DOCKER-USER rules are what make the fix last.
  # nsenter needs -U on the rootlesskit child pid; -n alone gets EPERM.
  systemd.user.services.docker-forward-accept = {
    description = "Force FORWARD policy ACCEPT in the rootless Docker netns so user-bridge containers have egress";
    after = ["docker.service"];
    wantedBy = ["docker.service"];
    path = [pkgs.util-linux pkgs.iptables pkgs.coreutils];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = pkgs.writeShellScript "docker-forward-accept" ''
        set -eu
        sd="$XDG_RUNTIME_DIR/dockerd-rootless"
        for _ in $(seq 1 50); do [ -f "$sd/child_pid" ] && break; sleep 0.2; done
        cpid="$(cat "$sd/child_pid")"
        ipt() { nsenter -U -n --preserve-credentials -t "$cpid" -- iptables "$@"; }
        ipt -P FORWARD ACCEPT
        # DOCKER-USER survives network churn; br->br is left to DOCKER-ISOLATION.
        ipt -C DOCKER-USER -o tap0 -j ACCEPT 2>/dev/null \
          || ipt -I DOCKER-USER -o tap0 -j ACCEPT
        ipt -C DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT 2>/dev/null \
          || ipt -I DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
      '';
    };
  };
}
