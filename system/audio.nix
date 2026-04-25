{inputs, ...}: {
  
  imports = [ inputs.musnix.nixosModules.musnix ];

  musnix = {
    enable = true;
    rtirq = {
      enable = true;
      resetAll = 1;
      prioLow = 0;
      nameList = "rtc0 snd";
    };
  };

  services.pipewire = {
    enable = true;
    pulse.enable = true;
    alsa.enable = true;
    jack.enable = true;
    
    # One and only nix audio configuration for audio, just because I have wireplumber
    wireplumber.extraConfig."99-audio-priority" = {
      "api.alse.period-size" = 1024;
      "api.alsa.headroom"    = 8192;
    };
  };
  #                       🥺
  # Audio just hungry... 👉👈
  # Give it some CPU time.... plss....
  #security.pam.loginLimits = [
  #  { domain = "@audio"; item = "memlock";  type = "-";    value = "unlimited";  }
  #  { domain = "@audio"; item = "rtprio";   type = "-";    value = "99";         }
  #  { domain = "@audio"; item = "nofile";   type = "soft"; value = "99999";      }
  #  { domain = "@audio"; item = "nofile";   type = "hard"; value = "99999";      }
  #];
  environment.pathsToLink = [
    "/lib/lv2"
    "/lib/ladspa"
    "/lib/vst"
    "/lib/vst3"
  ];

}
