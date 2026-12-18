{ lib
, stdenvNoCC
, fetchzip
}:

# The NVIDIA Streamline DLLs VODKA loads (the members of the launcher's
# "streamline" runtime), pinned to 2.12: vkd3d-proton misbehaves with later
# versions. The jails point LARP_STREAMLINE_DIR here, which takes precedence
# over the launcher's own (2.14.x) download.

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "streamline";
  version = "2.12.0";

  src = fetchzip {
    url = "https://github.com/NVIDIA-RTX/Streamline/releases/download/v${finalAttrs.version}/streamline-sdk-v${finalAttrs.version}.zip";
    stripRoot = false;
    hash = "sha256-253vsESPMrkUT4wGHgitIjMxfv7sY7faUFOQSFbHpPQ=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    for f in sl.interposer sl.common sl.dlss_g sl.reflex sl.pcl nvngx_dlssg; do
      install -Dm644 bin/x64/$f.dll $out/$f.dll
    done
    install -Dm644 license.txt $out/license.txt
    runHook postInstall
  '';

  meta = {
    description = "NVIDIA Streamline runtime DLLs (DLSS frame generation, Reflex)";
    homepage = "https://github.com/NVIDIA-RTX/Streamline";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
