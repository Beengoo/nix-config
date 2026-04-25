{pkgs, ...}: {
	networking.hostName = "nixos";
	networking.networkmanager.enable = true;
	networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];
	networking.firewall = {
	  allowedTCPPorts = [];
	  allowedTCPPortRanges = [];
	  allowedUDPPortRanges = [];
	
	  extraCommands = ''
	    # Replace eth0 with your LAN interface (ip a to check)
	    LAN="eth0"
	
	    # TCP ports 5900, 8000
	    iptables -A nixos-fw -i $LAN -p tcp --dport 5900 -j nixos-fw-accept
	    iptables -A nixos-fw -i $LAN -p tcp --dport 8000 -j nixos-fw-accept
	
	    # TCP range 1714-1764
	    iptables -A nixos-fw -i $LAN -p tcp --dport 1714:1764 -j nixos-fw-accept
	
	    # UDP range 1714-1764
	    iptables -A nixos-fw -i $LAN -p udp --dport 1714:1764 -j nixos-fw-accept
	  '';
	
	  extraStopCommands = ''
	    iptables -D nixos-fw -i eth0 -p tcp --dport 5900 -j nixos-fw-accept 2>/dev/null || true
	    iptables -D nixos-fw -i eth0 -p tcp --dport 8000 -j nixos-fw-accept 2>/dev/null || true
	    iptables -D nixos-fw -i eth0 -p tcp --dport 1714:1764 -j nixos-fw-accept 2>/dev/null || true
	    iptables -D nixos-fw -i eth0 -p udp --dport 1714:1764 -j nixos-fw-accept 2>/dev/null || true
	  '';
};}
