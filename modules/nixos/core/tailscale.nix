{
  config,
  pkgs,
  user,
  ...
}: {
  services.tailscale.enable = true;
  services.tailscale.package = pkgs.pinned.unstable.tailscale;
  # --operator: the eww VPN panel runs `tailscale up/down/switch/set` without sudo.
  services.tailscale.extraSetFlags = ["--netfilter-mode=nodivert" "--operator=${user}"];
  # The default 1280 MTU black-holes on the iPhone hotspot (path MTU ~1200):
  # SSH hangs at key exchange while ping still works.
  systemd.services.tailscaled.environment.TS_DEBUG_MTU = "1100";

  # With no netmap (stale clock at boot, after `tailscale switch`) resolved gets
  # no tailnet resolver, and tailscaled is slow to retry; re-push it if missing.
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
    # Discord voice hangs at "DTLS connecting" on a tailscale0 ICE candidate; dropping
    # tailnet-sourced traffic headed off-tailnet makes it fall back to wlan0.
    # Breaks exit nodes / subnet routes. https://github.com/Legcord/Legcord/issues/1011
    # Port 53 is exempt: tailscaled's upstream DNS query can leave from a 100.x
    # source after a network change, and dropping it breaks MagicDNS.
    # The ACCEPTs come after the DROP so that -I puts them above it.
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
