{ appimageTools
, fetchurl
, symlinkJoin
}:

let
  pname = "epic-games-launcher";
  version = "0.137.0";
  build = "gee72a20";

  src = fetchurl {
    url = "https://content-download-egs.distro.on.epicgames.com/Builds/EGLv2/${version}%2B${build}/Linux/EpicGamesLauncher-x86_64.AppImage";
    hash = "sha256-sKJ2BK8FEena4bUV+bBC0bgB6j8x0WIpoP0ti9uKmN0=";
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
