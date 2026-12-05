# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ pkgs, inputs, ... }:

let
  prime-run = pkgs.writeShellScriptBin "prime-run" ''
    export __NV_PRIME_RENDER_OFFLOAD=1
    export __GLX_VENDOR_LIBRARY_NAME=nvidia
    export __VK_LAYER_NV_optimus=NVIDIA_only
    exec "$@"
  '';
in
{
  imports = [
    ./system/users.nix
    ./hardware-configuration.nix
    ./system/services.nix
    ./system/audio.nix
    ./system/hardware.nix
    ./system/fonts.nix
    ./system/zerotierone.nix
    ./system/boot.nix
    ./system/network.nix
    ./system/eac
  ];
  environment.sessionVariables.XDG_DATA_DIRS = [
    "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
    "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
  ];
  # darling refuses to run without setuid (replaces the dropped programs.darling module)
  security.wrappers.darling = {
    source = pkgs.lib.getExe (pkgs.callPackage ./home/localpkgs/darling { });
    owner = "root";
    group = "root";
    setuid = true;
  };

  networking.hosts = { "0.0.0.0" = [ "paradise-s1.battleye.com" "test-s1.battleye.com" "paradiseenhanced-s1.battleye.com" ]; };

  environment.systemPackages = with pkgs; [
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
    virt-manager
    virt-viewer
    gsettings-desktop-schemas
    gtk3
    glib
    virtiofsd
    nh
    proton-vpn-cli
    prime-run
    opentabletdriver
    git
    openvpn
    pipewire.jack
    bubblewrap
    pulseaudio
    neovim
    jq
    mindustry-server
    tmux
    home-manager
    sshfs
    docker
    docker-compose
    fuse3
    kdePackages.kio
    kdePackages.kde-cli-tools
    kdePackages.qtwayland
    kdePackages.kio-fuse
    kdePackages.konsole
    kdePackages.kwallet
    kdePackages.kio
    kdePackages.kio-extras
    wireguard-tools
  ];
  environment.sessionVariables = {
    LD_LIBRARY_PATH = [ "${pkgs.pipewire.jack}/lib" ];
    # nix's store=auto resolves to the read-only local store here instead of the
    # daemon; point every shell at the daemon so nix/nixos-rebuild can write.
    NIX_REMOTE = "daemon";
  };
  # Some stuff for KDE to make app chooser work
  environment.etc."xdg/menus/applications.menu".text = ''
    <!DOCTYPE Menu PUBLIC "-//freedesktop//DTD Menu 1.0//EN"
     "http://www.freedesktop.org/standards/menu-spec/menu-1.0.dtd">
    <Menu>
      <Name>Applications</Name>
      <Directory>kde-main.directory</Directory>
      <DefaultAppDirs/>
      <DefaultDirectoryDirs/>
      <DefaultMergeDirs/>
      <Include>
        <All/>
      </Include>
    </Menu>
  '';

  xdg.mime = {
    enable = true;
    defaultApplications = {
      "inode/directory" = "org.kde.dolphin.desktop";
    };
  };

  programs = {
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        atk
        cairo
        dbus
        fontconfig
        freetype
        gdk-pixbuf
        glib
        imlib2
        glew
        gtk3
        libxft
        libGL
        alsa-lib
        libGLU
        libXtst
        harfbuzz
        libXxf86vm
        libudev-zero
        libx11
        libxcursor
        libxext
        libxcb-wm
        libxcb-keysyms
        libxcb
        libxcb-render-util
        libxcb-image
        libxi
        libxinerama
        libxkbcommon
        vulkan-loader
        libglvnd
        wayland
        libxrandr
        libxrender
        libxtst
        libxxf86vm
        libz
        mesa
        pango
        stdenv.cc.cc.lib
        zlib
      ];
    };
    zsh.enable = true;
    hyprland = {
      enable = true;
      xwayland.enable = true;
      withUWSM = true;
    };
    steam.enable = true;
    nano.enable = false;
    ssh.startAgent = true;
  };

  security.sudo.extraRules = [
    {
      users = [ "beengoo" ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  security.rtkit.enable = true;
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      swtpm.enable = true;
    };
  };
  virtualisation.docker = {
    enable = true;
    rootless = {
      enable = true;
      setSocketVariable = true;
    };
  };
  nix.extraOptions = ''
    use-xdg-base-directories = true
  '';

  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
  time.timeZone = "Europe/Kyiv";
  i18n.defaultLocale = "en_US.UTF-8";
  security = {
    polkit.enable = true;
    pam = {
      services = {
        ags = { };
        greetd.enableGnomeKeyring = true;
      };
    };
  };
  # Secure Boot entry for Easy Anti-Cheat Linux v2 games, see system/eac
  eac.enable = true;

  system.stateVersion = "26.05";
}
