{
  description = "My nix config";
  inputs = {
    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    musnix.url = "github:musnix/musnix";
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs"; # this line is optional, prevents downloading two versions of nixpkgs but disables cache
    };
    affinity-nix.url = "github:mrshmllow/affinity-nix";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    youtube-music = {
      url = "github:h-banii/youtube-music-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hytale-launcher.url = "github:TNAZEP/HytaleLauncherFlake";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = { nixpkgs, home-manager, zen-browser, youtube-music
    , hytale-launcher, musnix, affinity-nix, noctalia, ... }@inputs:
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

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        config.permittedInsecurePackages =
          [ "electron-38.8.4" "openssl-1.1.1w" ];
        overlays = [ lazer-pkg carla-patched-pkg qt6ct-kde-pkg osu-lazer-pkg affinity-nix.overlays.default ];
      };
    in {
      nixosConfigurations = {
        nixos = nixpkgs.lib.nixosSystem {
          modules = [ ./configuration.nix ];
          specialArgs = { inherit system inputs musnix noctalia; };
        };
      };
      homeConfigurations = {
        beengoo = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit zen-browser;
            inherit youtube-music;
            inherit affinity-nix;
            inherit hytale-launcher;
          };
          modules = [ ./home.nix ];
        };
      };
    };
}
