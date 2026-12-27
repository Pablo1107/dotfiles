{ lib
, stdenvNoCC
, fetchurl
}:

# Darner ships a single Windows darner.exe; it carries its D3D12 runtime and the
# game's native program and writes them to native/ beside itself on the first
# start. It runs through umu/GE-Proton (see the jailed wrapper in flake.nix).
# The hash is the release notes' sha256 of darner.exe.

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "darner";
  version = "2026.12.27.01";

  src = fetchurl {
    url = "https://git.gtahub.st/TrustNo1/Darner/releases/download/v${finalAttrs.version}/darner.exe";
    hash = "sha256-tG2kdz8VS/D2DJ4FxgXlvlASd2uaEETS/zj80gy5oLQ=";
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 $src $out/share/darner/darner.exe
    runHook postInstall
  '';

  meta = {
    description = "Darner, a port of Xbox Series titles to Windows PCs (upstream Windows release)";
    homepage = "https://git.gtahub.st/TrustNo1/Darner";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
