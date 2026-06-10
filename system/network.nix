{ pkgs, ... }: {
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];

  networking.firewall = {
    allowedTCPPorts = [ 25565 8100 6567 ];
    allowedUDPPorts = [ 6567 ];

    extraCommands = ''
      LAN_SUBNET="192.168.1.0/27"

      # Block KDE Connect from ZeroTier, Docker, libvirt — all non-LAN virtual interfaces
      for IFACE in zt+ docker+ virbr+; do
        iptables -A nixos-fw -i $IFACE -p tcp --dport 1714:1764 -j DROP
        iptables -A nixos-fw -i $IFACE -p udp --dport 1714:1764 -j DROP
      done

      # Allow KDE Connect only from LAN subnet
      iptables -A nixos-fw -s $LAN_SUBNET -p tcp --dport 1714:1764 -j nixos-fw-accept
      iptables -A nixos-fw -s $LAN_SUBNET -p udp --dport 1714:1764 -j nixos-fw-accept

      # Other ports — LAN only
      iptables -A nixos-fw -s $LAN_SUBNET -p tcp --dport 5900 -j nixos-fw-accept
      iptables -A nixos-fw -s $LAN_SUBNET -p tcp --dport 8000 -j nixos-fw-accept
    '';

    extraStopCommands = ''
      LAN_SUBNET="192.168.1.0/27"

      for IFACE in zt+ docker+ virbr+; do
        iptables -D nixos-fw -i $IFACE -p tcp --dport 1714:1764 -j DROP 2>/dev/null || true
        iptables -D nixos-fw -i $IFACE -p udp --dport 1714:1764 -j DROP 2>/dev/null || true
      done

      iptables -D nixos-fw -s $LAN_SUBNET -p tcp --dport 1714:1764 -j nixos-fw-accept 2>/dev/null || true
      iptables -D nixos-fw -s $LAN_SUBNET -p udp --dport 1714:1764 -j nixos-fw-accept 2>/dev/null || true
      iptables -D nixos-fw -s $LAN_SUBNET -p tcp --dport 5900 -j nixos-fw-accept 2>/dev/null || true
      iptables -D nixos-fw -s $LAN_SUBNET -p tcp --dport 8000 -j nixos-fw-accept 2>/dev/null || true
    '';
  };
}

