{
  networking.networkmanager.enable = true;
  networking.nameservers = ["1.1.1.1"];
  # Tailscale MagicDNS needs a DNS manager it can own without racing the network
  # stack. Without systemd-resolved, tailscaled falls back to the "openresolv"
  # mode and registers 100.100.100.100 in /etc/resolv.conf directly — but every
  # time NetworkManager regenerates resolv.conf (e.g. an iPhone-hotspot reconnect),
  # it wipes tailscale's resolver entry. The resolver then has no upstreams and
  # SERVFAILs *all* queries, including the host's own *.ts.net name. Enabling
  # systemd-resolved gives tailscaled a stable D-Bus split-DNS interface (tailnet
  # suffix -> 100.100.100.100, everything else -> normal DNS); NixOS auto-switches
  # NetworkManager to the resolved backend so the two cooperate instead of fighting
  # over resolv.conf. Survives network changes.
  services.resolved.enable = true;
  networking.firewall.enable = true;

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
}
