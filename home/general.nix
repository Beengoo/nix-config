{pkgs, ...}: {
  home = {
    username = "beengoo";
    homeDirectory = "/home/beengoo";
    stateVersion = "26.05";
    shellAliases = {
      g = "git";
      hs = "nh home switch";
      os = "nh os switch";
      cg = "nh clean all";

      sudoe = "sudo -E";
      s = "systemctl";
      j = "journalctl";

      enix = "e ~/nix";
      e = "nvim";
      cdp = "cd ~/Projects/";
      R = "reboot";
      P = "poweroff";
      
      # shell access to
      pinev = "ssh admin@91.99.56.10";
      pineg = "ssh root@10.247.201.234";
    };
  };
  xdg = {
    mime.enable = true;
    portal.configPackages = [ pkgs.xdg-desktop-portal-hyprland ];
  };
  wayland.windowManager.hyprland.xwayland.enable = true;
}
