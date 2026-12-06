{ pkgs, ... }: {
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];

  networking.firewall = {
    allowedTCPPorts = [ 2929 ];
    allowedUDPPorts = [ ];

    # NectarLink, LAN interfaces only
    interfaces = let
      lan = {
        allowedUDPPorts = [
          5353 # mDNS discovery
          7718 # NectarLink QUIC (pinned via ~/.local/share/Nectarlink/port)
        ];
      };
    in {
      enp13s0 = lan;
      wlp12s0 = lan;
    };
  };
}
