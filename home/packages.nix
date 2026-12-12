{
  config,
  pkgs,
  hytale-launcher,
  nix-gaming,
  nectarlink,
  ...
}:
{
  home.packages = with pkgs; [
    nix-gaming.packages.${pkgs.stdenv.hostPlatform.system}.osu-stable
    android-tools
    uv
    ant
    postman
    lycheeslicer
    bottles
    xwayland-satellite
    thunderbird
    yt-dlp
    # Broken as for now
    #anytype
    xclip
    drawy
    appimage-run
    brightnessctl
    (pkgs.writeShellScriptBin "btop" ''
      exec env LD_LIBRARY_PATH=/run/opengl-driver/lib:${pkgs.btop}/lib ${pkgs.btop}/bin/btop "$@"
    '')
    calf
    lsp-plugins
    liblo
    carla-patched
    cava
    claude-code
    cliphist
    concord-tui
    dbeaver-bin
    ddcutil
    evolution-data-server
    ffmpeg
    fzf
    gnome-network-displays
    inkscape
    gpu-screen-recorder
    gradle
    gthumb
    gparted-full
    hypridle
    hyprlock
    hyprshot
    hytale-launcher.packages.${pkgs.system}.default
    # upstream flake lacks aws-lc, which nixpkgs' cargo hook now requires (AWS_LC_SYS_USE_SYSTEM=1)
    (nectarlink.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.aws-lc ];
      # The app rewrites ~/.config/autostart/nectarlink.desktop on every start with
      # current_exe(), i.e. the unwrapped /nix/store/.../.nectarlink-desktop-wrapped.
      # That skips the wrapper below (no GStreamer -> "PC doesn't support screen
      # sharing") and pins a stale store path. Point launchers at the profile wrapper.
      postPatch = (old.postPatch or "") + ''
        substituteInPlace desktop/app/src/linux/autostart.rs \
          --replace-fail 'launcher_from(exe, std::env::var_os("APPIMAGE")' \
                         'launcher_from(Path::new("${config.xdg.stateHome}/nix/profile/bin/nectarlink-desktop"), std::env::var_os("APPIMAGE")'
      '';
      # Sharing the PC screen to the phone on Wayland runs `gst-launch-1.0 pipewiresrc ...`
      # via the ScreenCast portal; without these on PATH the feature is silently unavailable.
      preFixup = (old.preFixup or "") + ''
        qtWrapperArgs+=(
          --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.gst_all_1.gstreamer ]}
          --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : ${
            pkgs.lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" (with pkgs.gst_all_1; [
              gstreamer
              gst-plugins-base # videoconvert, videoscale, gl{upload,colorconvert,download}
              gst-plugins-good
              pkgs.pipewire # pipewiresrc
            ])
          }
        )
      '';
    }))
    jdk21
    gsettings-desktop-schemas
    jdt-language-server
    intellij-idea
    discord-canary
    discord # home/localpkgs/discord (upstream nixpkgs package, bumped via its update.py)
    equibop
    kdePackages.kmenuedit
    kdePackages.ark
    kdePackages.dolphin
    kdePackages.gwenview
    hyprpicker
    krita
    librecad
    libreoffice-qt-fresh
    matugen
    maven
    mumble
    networkmanagerapplet
    nixd
    nixfmt
    nodejs
    ostree
    osu-lazer
    featherplay # home/localpkgs/featherplay (GitHub release AppImage)
    pavucontrol
    pear-desktop
    prismlauncher
    (pkgs.python3.withPackages (
      ps: with ps; [
        requests
        pandas
        mido
        python-rtmidi
      ]
    ))
    python3Packages.pip
    qpwgraph
    ripgrep
    rnnoise-plugin
    xkbutils
    scrcpy
    signal-desktop
    stoat-desktop
    telegram-desktop
    unzip
    vintagestory
    vlc
    vscode
    wayvnc
    wf-recorder
    whois
    wl-clipboard
    wlsunset
    xauth
    zip
  ];
  # Why everybody forget about prime offload?
  # Oh wait.. I know..
  xdg.desktopEntries.hytale-launcher = {
    name = "Hytale";
    genericName = "Hytale Launcher";
    comment = "Launch Hytale";
    exec = "env __NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only __GLX_VENDOR_LIBRARY_NAME=nvidia hytale-launcher %U";
    icon = "hytale-launcher";
    terminal = false;
    categories = [ "Game" ];
    startupNotify = true;
  };
  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };
  # Disabled along with anytype above: ${pkgs.anytype} would still force the build
  #  xdg.desktopEntries.anytype = {
  #    name = "Anytype";
  #    comment = "Project management and knowledge workspace";
  #    exec = "${pkgs.anytype}/bin/anytype %u";
  #    terminal = false;
  #    type = "Application";
  #    icon = "anytype";
  #    categories = [
  #      "Utility"
  #      "Office"
  #      "Calendar"
  #      "ProjectManagement"
  #    ];
  #    mimeType = [ "x-scheme-handler/anytype" ];
  #    settings = {
  #      StartupWMClass = "anytype";
  #      Keywords = "project management;";
  #    };
  #  };
  services.ollama = {
    enable = false;
    acceleration = "cuda";
  };
  # Currently no need for switch to jetbrains.idea package
  nixpkgs.config.permittedInsecurePackages = [
    "intellij-idea-oss-2025.3.4"
  ];
  nixpkgs.config.allowUnfree = true;
  # gtk2 is marked broken upstream, but calf's GUI still needs it
  nixpkgs.config.problems.handlers."gtk+".broken = "warn";
  programs = {
    zsh = {
      enable = true;
    };
    starship = {
      enable = true;
    };
    obs-studio = {
      enable = true;
      package = (pkgs.obs-studio.override { cudaSupport = true; });
      plugins = with pkgs.obs-studio-plugins; [ obs-pipewire-audio-capture ];
    };
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
    home-manager.enable = true;
    fzf = {
      enable = true;
    };
    carapace = {
      enable = true;
      enableNushellIntegration = true;
      enableZshIntegration = true;
    };
  };
}
