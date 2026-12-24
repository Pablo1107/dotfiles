{ lib
, stdenvNoCC
, fetchzip
, callPackage
, jq
}:

# 4PlayersCoop ships vodka-coop.exe, a patched build of VODKA v0.7.3, plus
# ScriptHook VI and its plugin under runtime/. Its v0.9.x support is only a
# source patch so far (PR 17, rebased in vodka-coop-host.patch), so the
# release's exe is replaced by a host built from VODKA v0.9.2's source with it
# (vodka-coop-host.nix); runtime/ is unchanged since v2.1.0. The host is
# paired with its own VODKA release's runtime (shader-replace/ matching the
# host, linux/run.sh) instead of the vodka package's. Saves, the Proton prefix
# and the optional runtimes (DLSS, FSR, Streamline, MFG) come from the vodka
# install at run time, see vodka-coop-play.sh and the jailed wrapper in
# flake.nix.

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "vodka-coop";
  version = "2.1.0";

  src = fetchzip {
    url = "https://github.com/vyksav/4PlayersCoop/releases/download/v${finalAttrs.version}/4PlayersCoop-v${finalAttrs.version}-Windows-x64.zip";
    stripRoot = false;
    hash = "sha256-KYCTWOXqCfNcXX5L+I+qGZ9d13l7OoJDk6HRBdsyyhk=";
  };

  # The VODKA release the host is built from (vodka-coop-host.nix's version).
  vodkaVersion = "0.9.2";
  vodka = fetchzip {
    url = "https://git.gtahub.st/AlphaJack/vodka_backup/releases/download/v${finalAttrs.vodkaVersion}/vodka-win64.zip";
    stripRoot = false;
    hash = "sha256-Dgkl7V7Yd95tcSRl9BBfN6Z6MneMZcw36YGlpg+/OGM=";
  };
  host = callPackage ./vodka-coop-host.nix {
    patches = [ ./vodka-coop-host.patch ];
    buildId = "4playerscoop-v${finalAttrs.version}";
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
    install -m644 ${finalAttrs.host}/bin/vodka.exe $dir/vodka-coop.exe
    rm $dir/Play-Coop.cmd
    substituteInPlace $dir/linux/run.sh \
      --replace-fail '"$(wine_path "$bin/vodka.exe")"' '"$(wine_path "$bin/vodka-coop.exe")"'
    install -m755 ${./vodka-coop-play.sh} $dir/linux/play-coop.sh
    substituteInPlace $dir/linux/play-coop.sh --subst-var-by jq ${lib.getExe jq} \
      --subst-var-by vodkaVersion ${finalAttrs.vodkaVersion}
    runHook postInstall
  '';

  meta = {
    description = "4PlayersCoop, shared-screen local co-op for VODKA (upstream Windows release)";
    homepage = "https://github.com/vyksav/4PlayersCoop";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ fromSource binaryNativeCode ];
  };
})
