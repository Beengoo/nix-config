{
  description = "My nix config";
  inputs = {
    nix-gaming.url = "github:fufexan/nix-gaming";
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    musnix.url = "github:musnix/musnix";
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs"; # this line is optional, prevents downloading two versions of nixpkgs but disables cache
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    youtube-music = {
      url = "github:h-banii/youtube-music-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hytale-launcher.url = "github:TNAZEP/HytaleLauncherFlake";
    eac.url = "github:Beengoo/EACv2ForNixOS";
    nectarlink = {
      url = "github:thtbee/nectarlink";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    {
      nixpkgs,
      home-manager,
      zen-browser,
      youtube-music,
      hytale-launcher,
      musnix,
      noctalia,
      nix-gaming,
      eac,
      nectarlink,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      lazer-pkg = final: prev: {
        Lazer = final.callPackage ./home/localpkgs/Lazer { };
      };
      carla-patched-pkg = final: prev: {
        carla-patched = final.callPackage ./home/localpkgs/carla-patched { };
      };
      qt6ct-kde-pkg = final: prev: {
        qt6ct-kde = final.callPackage ./home/localpkgs/qt6ct-kde { };
      };
      osu-lazer-pkg = final: prev: {
        osu-lazer = final.callPackage ./home/localpkgs/osu-lazer { };
      };
      discord-pkg = final: prev: {
        discord = final.callPackage ./home/localpkgs/discord { };
      };
      featherplay-pkg = final: prev: {
        featherplay = final.callPackage ./home/localpkgs/featherplay { };
      };
      darling-pkg = final: prev: {
        darling = final.callPackage ./home/localpkgs/darling { };
      };

      calf-gtk-pkg = final: prev: {
        calf = prev.calf.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
          buildInputs =
            (old.buildInputs or [ ])
            ++ (with final; [
              gtk2
              cairo
              pango
              gdk-pixbuf
              glib
            ]);
          cmakeFlags = (old.cmakeFlags or [ ]) ++ [
            "-DWANT_GUI=ON"
            "-DWANT_LV2_GUI=ON"
          ];
          postInstall = (old.postInstall or "") + ''
            ln -sf $out/lib/calf/libcalf.so $out/lib/lv2/calf.lv2/calf.so
            ln -sf $out/lib/calf/libcalflv2gui.so $out/lib/lv2/calf.lv2/calflv2gui.so
          '';
        });
      };
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        config.permittedInsecurePackages = [
          "electron-38.8.4"
          "openssl-1.1.1w"
        ];
        overlays = [
          lazer-pkg
          carla-patched-pkg
          qt6ct-kde-pkg
          calf-gtk-pkg
          osu-lazer-pkg
          darling-pkg
          discord-pkg
          featherplay-pkg
        ];
      };
    in
    {
      nixosConfigurations = {
        nixos = nixpkgs.lib.nixosSystem {
          modules = [
            ./configuration.nix
            eac.nixosModules.default
          ];
          specialArgs = {
            inherit
              system
              inputs
              musnix
              noctalia
              ;
          };
        };
      };
      homeConfigurations = {
        beengoo = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit zen-browser;
            inherit youtube-music;
            inherit hytale-launcher;
            inherit nix-gaming;
            inherit nectarlink;
          };
          modules = [ ./home.nix ];
        };
      };
    };
}
