{ pkgs, config, ... }: {
  services.flatpak.enable = true;
  services.gnome.gcr-ssh-agent.enable = false;
  services.usbmuxd.enable = true;
  services.dbus.enable = true;
  services.logrotate.checkConfig = false;
  systemd.services.logrotate-checkconf.enable = false;
  services.speechd.enable = false;
  services.openssh.enable = true;
  services.upower = {
    enable = true;
    criticalPowerAction = "Hibernate";
  };
  
  # greeter
  services.greetd = {
    enable = true;
    restart = true;
    settings = {
      default_session = {
        user = "greeter";
        command = "${pkgs.tuigreet}/bin/tuigreet --sessions ${config.services.displayManager.sessionData.desktops}/share/xsessions:${config.services.displayManager.sessionData.desktops}/share/wayland-sessions:$SHELL --asterisks --remember --remember-session --cmd '${pkgs.uwsm}/bin/uwsm start -e -D Hyprland hyprland.desktop'";
      };
    };
  };

  systemd = {

    user.services.noctalia-logind = {
      description = "Logind monitor for Noctalia's lock screen";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "simple";
        ExecStart = pkgs.writeShellScript "noctalia-lock-bridge" ''
          exec ${pkgs.dbus}/bin/dbus-monitor --system \
            "type='signal',interface='org.freedesktop.login1.Session',member='Lock'" | \
          while IFS= read -r line; do
            case "$line" in
              *"member=Lock"*)
                /home/beengoo/.local/state/nix/profile/bin/noctalia-shell ipc call lockScreen lock
                ;;
            esac
          done
        '';
        Restart = "on-failure";
      };
    };

    user.services.polkit-gnome-authentication-agent-1 = {
      description = "polkit-gnome-authentication-agent-1";
      wantedBy = [ "graphical-session.target" ];
      wants = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "simple";
        ExecStart =
          "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
      };
    };

  };
  services.gnome.gnome-keyring.enable = true;

  services.tor = {
    enable = false;
    client = { enable = true; };
    torsocks = {
      enable = true;
      server = "127.0.0.1:9050";
    };
    settings = {
      DNSPort = 5353;
      AutomapHostsOnResolve = true;
    };
  };

  services.udisks2 = {
    enable = true;
    mountOnMedia = true;
  };
}
