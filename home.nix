{ youtube-music, zen-browser, ... }: {
  imports = [
    ./home/theme.nix
    ./home/packages.nix
    ./home/svars.nix
    ./home/general.nix
    youtube-music.homeManagerModules.default
    zen-browser.homeModules.beta
  ];
}
