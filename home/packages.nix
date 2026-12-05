{
  pkgs,
  hytale-launcher,
  nix-gaming,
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
    anytype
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
    jdk21
    gsettings-desktop-schemas
    jdt-language-server
    intellij-idea
    discord-canary
    discord
    equibop
    kdePackages.kmenuedit
    kdePackages.ark
    kdePackages.dolphin
    kdePackages.gwenview
    kdePackages.kdeconnect-kde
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
  xdg.desktopEntries.anytype = {
    name = "Anytype";
    comment = "Project management and knowledge workspace";
    exec = "${pkgs.anytype}/bin/anytype %u";
    terminal = false;
    type = "Application";
    icon = "anytype";
    categories = [
      "Utility"
      "Office"
      "Calendar"
      "ProjectManagement"
    ];
    mimeType = [ "x-scheme-handler/anytype" ];
    settings = {
      StartupWMClass = "anytype";
      Keywords = "project management;";
    };
  };
  services.ollama = {
    enable = false;
    acceleration = "cuda";
  };
  # Currently no need for switch to jetbrains.idea package
  nixpkgs.config.permittedInsecurePackages = [
    "intellij-idea-oss-2025.3.4"
  ];
  nixpkgs.config.allowUnfree = true;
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
