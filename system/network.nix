{ pkgs, ... }: {
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];

  networking.firewall = {
    allowedTCPPorts = [ 2929 ];
    allowedUDPPorts = [ ];

    # KDE Connect, LAN interfaces only
    interfaces = let
      kdeconnect = {
        allowedTCPPortRanges = [{ from = 1714; to = 1764; }];
        allowedUDPPortRanges = [{ from = 1714; to = 1764; }];
      };
    in {
      enp13s0 = kdeconnect;
      wlp12s0 = kdeconnect;
    };
  };
}
