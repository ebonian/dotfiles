{
  networking.networkmanager.enable = true;
  networking.nameservers = ["1.1.1.1"];
  # For Tailscale MagicDNS: without resolved, NetworkManager rewrites
  # resolv.conf on every reconnect and wipes tailscale's resolver.
  services.resolved.enable = true;
  networking.firewall.enable = true;

  services.openssh.enable = true;
}
