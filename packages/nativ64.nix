{ appimageTools
, fetchurl
, symlinkJoin
}:

let
  pname = "nativ64";
  version = "1.7.1";

  src = fetchurl {
    url = "https://git.gtahub.st/Panzanella/linux-native/releases/download/v${version}/nativ64-linux-${version}-x86_64.AppImage";
    hash = "sha256-jptk6GPQe5u2zLi8t9SEJxOyqQ9mYe6fzUmr2XxENVg=";
  };

  # The desktop entry (Exec=AppRun, so it's rewritten below) and icon live inside
  # the AppImage.
  contents = appimageTools.extract { inherit pname version src; };

  # The AppImage brings its own glibc, Python, PySide6, SDL3 and Vulkan loader, so
  # the FHS mostly provides /usr/bin/env bash for its scripts. hwdata and libdrm
  # give the launcher's card detection the PCI and amdgpu name tables.
  fhs = appimageTools.wrapType2 {
    inherit pname version src;
    extraPkgs = pkgs: [ pkgs.hwdata pkgs.libdrm ];
    # The launcher's checks and GPU selection only look for Vulkan manifests in
    # /usr/share and /etc, while NixOS keeps them under /run/opengl-driver.
    extraBwrapArgs = [ "--ro-bind-try /run/opengl-driver/share/vulkan/icd.d /etc/vulkan/icd.d" ];
  };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [ fhs ];

  postBuild = ''
    mkdir -p $out/share/applications
    sed 's/^Exec=AppRun$/Exec=${pname}/' ${contents}/nativ64-launcher.desktop \
      > $out/share/applications/nativ64.desktop
    install -Dm444 ${contents}/nativ64-launcher.svg \
      $out/share/icons/hicolor/scalable/apps/nativ64-launcher.svg
  '';

  meta = {
    description = "nativ64, a native Linux port of an Xbox Series title (upstream AppImage)";
    homepage = "https://git.gtahub.st/Panzanella/linux-native";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
