{ pkgs, zen-browser, hytale-launcher, ... }: {

  home.packages = with pkgs; [
    android-tools
    ant
    xwayland-satellite
    mindustry
    anytype
    drawy
    appimage-run
    brightnessctl
    btop
    calf
    carla-patched
    cava
    modrinth-app
    claude-code
    cliphist
    dbeaver-bin
    ddcutil
    discord-canary
    evolution-data-server
    ffmpeg
    fzf
    gnome-network-displays
    gpu-screen-recorder
    gradle
    gthumb
    hypridle
    hyprlock
    hyprshot
    hytale-launcher.packages.${pkgs.system}.default
    jdk21
    jdt-language-server
    jetbrains.idea-oss
    kdePackages.kmenuedit
    kdePackages.ark
    kdePackages.dolphin
    kdePackages.gwenview
    kdePackages.kdeconnect-kde
    krita
    librecad
    libreoffice-qt-fresh
    lsp-plugins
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
    python3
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
    zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    zip
  ];
  # Why everybody forget about prime offload?
  # Oh wait.. I know..
  xdg.desktopEntries.hytale-launcher = {
    name = "Hytale";
    genericName = "Hytale Launcher";
    comment = "Launch Hytale";
    exec =
      "env __NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only __GLX_VENDOR_LIBRARY_NAME=nvidia hytale-launcher %U";
    icon = "hytale-launcher";
    terminal = false;
    categories = [ "Game" ];
    startupNotify = true;
  };
  xdg.desktopEntries.anytype = {
    name = "Anytype";
    comment = "Project management and knowledge workspace";
    exec = "${pkgs.anytype}/bin/anytype %u";
    terminal = false;
    type = "Application";
    icon = "anytype";
    categories = [ "Utility" "Office" "Calendar" "ProjectManagement" ];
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
  programs = {
    zsh = { enable = true; };
    noctalia-shell = {
      enable = true;
      systemd.enable = false;
    };
    starship = { enable = true; };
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
    fzf = { enable = true; };
    carapace = {
      enable = true;
      enableNushellIntegration = true;
      enableZshIntegration = true;
    };
  };
}
