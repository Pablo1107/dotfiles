{ appimageTools
, fetchurl
, symlinkJoin
}:

let
  pname = "epic-games-launcher";
  version = "0.139.0";
  build = "g4a988bb";

  src = fetchurl {
    url = "https://content-download-egs.distro.on.epicgames.com/Builds/EGLv2/${version}%2B${build}/Linux/EpicGamesLauncher-x86_64.AppImage";
    hash = "sha256-eHcryG8aTHtQbHEnKHfMn03povXDGllctU33U+fRe1M=";
  };

  # The desktop entry (Exec=EpicGamesLauncher, so it's rewritten below) and
  # icons live inside the AppImage.
  contents = appimageTools.extract { inherit pname version src; };

  # The AppImage bundles its own GTK, WebKit and GStreamer, so the FHS only has
  # to run it.
  fhs = appimageTools.wrapType2 { inherit pname version src; };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [ fhs ];

  postBuild = ''
    mkdir -p $out/share/applications
    sed 's/^Exec=EpicGamesLauncher /Exec=${pname} /' ${contents}/epic-games-launcher.desktop \
      > $out/share/applications/epic-games-launcher.desktop
    cp -r ${contents}/usr/share/icons $out/share/icons
  '';

  meta = {
    description = "Epic Games Launcher (upstream AppImage)";
    homepage = "https://store.epicgames.com";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
