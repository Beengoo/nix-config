{ youtube-music, ... }: {
  imports = [
    ./home/theme.nix
    ./home/packages.nix
    ./home/svars.nix
    ./home/general.nix
    youtube-music.homeManagerModules.default
  ];
}
