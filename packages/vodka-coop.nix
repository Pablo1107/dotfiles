{ lib
, stdenvNoCC
, fetchzip
, jq
}:

# 4PlayersCoop ships vodka-coop.exe, a patched build of VODKA v0.7.3, plus
# ScriptHook VI and its plugin under runtime/. It's meant to be extracted on
# top of a v0.7.3 install, so it's paired here with that release's runtime
# (shader-replace/ matching the host, linux/run.sh) instead of the vodka
# package's. Saves, the Proton prefix and the optional runtimes (DLSS, FSR,
# Streamline, MFG) come from the vodka install at run time, see
# vodka-coop-play.sh and the jailed wrapper in flake.nix.

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "vodka-coop";
  version = "2.0.1";

  src = fetchzip {
    url = "https://github.com/vyksav/4PlayersCoop/releases/download/v${finalAttrs.version}/4PlayersCoop-v${finalAttrs.version}-Windows-x64.zip";
    stripRoot = false;
    hash = "sha256-j+MIWTYIRrKLjXbVL87ae4XU9X9KDe7+pc1XdMLO5e8=";
  };

  # The VODKA release the mod's host is built from (PROVENANCE.json, upstream.vodka).
  vodkaVersion = "0.7.3";
  vodka = fetchzip {
    url = "https://github.com/skuza-oss/vodka/releases/download/v${finalAttrs.vodkaVersion}/vodka-win64.zip";
    stripRoot = false;
    hash = "sha256-KH2ZJdZCfpkX14wBzZAMvfrxlD02slKsYGuhz9S4Aak=";
  };

  dontBuild = true;

  # run.sh needs vodka.exe in place (layout check) but starts vodka-coop.exe.
  # Play-Coop.cmd / launch-coop.ps1 are replaced by linux/play-coop.sh.
  installPhase = ''
    runHook preInstall
    dir=$out/share/vodka-coop
    mkdir -p $dir/linux
    cp -r ${finalAttrs.vodka}/{vodka.exe,shader-replace} $dir/
    install -m755 ${finalAttrs.vodka}/linux/*.sh $dir/linux/
    cp -r $src/. $dir/
    rm $dir/Play-Coop.cmd
    substituteInPlace $dir/linux/run.sh \
      --replace-fail '"$(wine_path "$bin/vodka.exe")"' '"$(wine_path "$bin/vodka-coop.exe")"'
    install -m755 ${./vodka-coop-play.sh} $dir/linux/play-coop.sh
    substituteInPlace $dir/linux/play-coop.sh --subst-var-by jq ${lib.getExe jq}
    runHook postInstall
  '';

  meta = {
    description = "4PlayersCoop, shared-screen local co-op for VODKA (upstream Windows release)";
    homepage = "https://github.com/vyksav/4PlayersCoop";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
