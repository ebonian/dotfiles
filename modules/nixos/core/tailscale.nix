{
  config,
  pkgs,
  ...
}: {
  services.tailscale.enable = true;
  services.tailscale.package = pkgs.pinned.unstable.tailscale;
  services.tailscale.extraSetFlags = ["--netfilter-mode=nodivert"];
  # Cap the tailscale0 tunnel MTU. Default is 1280, but low-MTU uplinks
  # (e.g. iPhone Personal Hotspot, path MTU ~1200) black-hole the oversized
  # WireGuard packets — SSH hangs at the post-quantum KEX reply while ping
  # still works. 1100 keeps every outer packet under the path limit.
  systemd.services.tailscaled.environment.TS_DEBUG_MTU = "1100";

  # MagicDNS only exists while tailscaled holds a netmap; with no netmap there
  # is no DNS config to hand systemd-resolved, and tailscale0 sits in resolved
  # with no resolver at all. That happens on a stale-clock boot (see
  # boot.initrd.kernelModules) and again after `tailscale switch`. tailscaled
  # does recover by itself, but on its own retry schedule — which is why
  # re-running `tailscale set --accept-dns` by hand looked like the cure. This
  # re-pushes on our schedule instead, and only when resolved is actually
  # missing the tailnet resolver.
  systemd.services.tailscale-magicdns-resync = {
    description = "Re-apply Tailscale MagicDNS once clock and netmap are available";
    after = ["tailscaled.service" "network-online.target" "systemd-timesyncd.service"];
    wants = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    path = [config.services.tailscale.package pkgs.systemd pkgs.gnugrep pkgs.coreutils];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "tailscale-magicdns-resync" ''
        # A wrong clock is the usual reason there is no netmap, so wait for the
        # sync rather than racing it. ~10 min covers a late hotspot.
        for _ in $(seq 120); do
          [ "$(timedatectl show -p NTPSynchronized --value)" = yes ] && break
          sleep 5
        done

        # `tailscale status` only exits 0 once the backend is Running.
        for _ in $(seq 60); do
          tailscale status >/dev/null 2>&1 && break
          sleep 5
        done

        # Healthy already? Then leave the working config alone.
        resolvectl dns tailscale0 2>/dev/null | grep -q 100.100.100.100 && exit 0

        tailscale set --accept-dns=false && exec tailscale set --accept-dns=true
      '';
    };
  };

  networking.firewall = {
    # Fix Discord voice stuck on "DTLS connecting" when Tailscale is up. Discord's
    # WebRTC (in Legcord/Vesktop) binds an ICE socket to the tailscale0 interface,
    # then hangs the DTLS handshake on it. Drop any tailnet-sourced packet leaving
    # the tailnet so that candidate fails fast and WebRTC falls back to wlan0. This
    # only touches traffic sourced from the 100.64/10 CGNAT range headed off-tailnet,
    # so normal internet and tailnet peer/SSH traffic are unaffected. MagicDNS is NOT
    # automatically safe here — see the port 53 exemption below.
    # (Would interfere only with peer-advertised subnet routes or an exit node, which
    # this host doesn't use.) See https://github.com/Legcord/Legcord/issues/1011
    # DNS must be exempted from that DROP. tailscaled's own forwarder sends the
    # upstream query for the ts.net. route (199.247.155.53 — public, i.e. off-tailnet)
    # and, after a "LinkChange: major, rebinding", may bind it to the tailscale0
    # source address (100.x). The blanket DROP then swallows it silently, so the
    # resolver logs `no upstream resolvers set, returning SERVFAIL` and raises
    # health(warnable=dns-forward-failing) — MagicDNS stops resolving until something
    # makes tailscaled re-pick a source address. That is all the manual
    # `tailscale set --accept-dns=false && tailscale set --accept-dns=true` dance ever
    # did, which is why it "fixed" it every time and why it kept coming back after the
    # next wifi/hotspot switch. Verified: `ping -I 100.93.117.83 199.247.155.53` was
    # 100% loss while the same ping from the default source was clean.
    # NOTE: these ACCEPTs are inserted AFTER the DROP so that -I lands them ABOVE it.
    # Discord's WebRTC/DTLS candidate uses ephemeral UDP ports, not 53, so the
    # Legcord fix above still works.
    extraCommands = ''
      iptables -I OUTPUT -s 100.64.0.0/10 ! -d 100.64.0.0/10 -j DROP
      iptables -I OUTPUT -s 100.64.0.0/10 ! -d 100.64.0.0/10 -p udp --dport 53 -j ACCEPT
      iptables -I OUTPUT -s 100.64.0.0/10 ! -d 100.64.0.0/10 -p tcp --dport 53 -j ACCEPT
    '';
    extraStopCommands = ''
      iptables -D OUTPUT -s 100.64.0.0/10 ! -d 100.64.0.0/10 -p tcp --dport 53 -j ACCEPT || true
      iptables -D OUTPUT -s 100.64.0.0/10 ! -d 100.64.0.0/10 -p udp --dport 53 -j ACCEPT || true
      iptables -D OUTPUT -s 100.64.0.0/10 ! -d 100.64.0.0/10 -j DROP || true
    '';
  };
}
