{
  lib,
  appimageTools,
  fetchurl,
}:

let
  pname = "featherplay";

  # Update manually: bump version, then refresh hash with
  #   nix-prefetch-url https://github.com/candygoogy/featherplay/releases/download/v<version>/featherplay-x86_64.AppImage
  #   (or set hash = lib.fakeHash and copy the one from the build error)
  version = "0.10.1";

  src = fetchurl {
    url = "https://github.com/candygoogy/featherplay/releases/download/v${version}/featherplay-x86_64.AppImage";
    hash = "sha256-BRKg1j6WI4tuSv0ZzCe+YGwsZ0/a+9xJ7+z4YzQlTT0=";
  };

  appimageContents = appimageTools.extract {
    inherit pname version src;
  };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Slint UI (dlopens wayland/x11/GL) + ALSA audio
  extraPkgs =
    pkgs: with pkgs; [
      fontconfig
      freetype
      libGL
      libxkbcommon
      wayland
      alsa-lib
      pipewire
      libx11
      libxcb
      libxcursor
      libxi
      libxext
      libxrender
      libxfixes
    ];

  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/usr/share/applications/dev.candygoogy.featherplay.desktop \
      $out/share/applications/dev.candygoogy.featherplay.desktop
    cp -r ${appimageContents}/usr/share/icons $out/share/
    install -Dm644 ${appimageContents}/usr/share/metainfo/dev.candygoogy.featherplay.metainfo.xml \
      $out/share/metainfo/dev.candygoogy.featherplay.metainfo.xml
  '';

  meta = {
    description = "Native, lightweight YouTube Music player (unofficial; Rust + Slint)";
    homepage = "https://github.com/candygoogy/featherplay";
    changelog = "https://github.com/candygoogy/featherplay/releases/tag/v${version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    maintainers = [ ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "featherplay";
  };
}
