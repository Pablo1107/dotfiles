{ lib
, rustPlatform
, fetchFromGitHub
, fetchzip
, fetchPnpmDeps
, pnpmConfigHook
, pnpm_11
, nodejs
, pkg-config
, gtk3
, webkitgtk_4_1
, libsoup_3
, glib
, dbus
, cairo
, gdk-pixbuf
}:

# Upstream stopped attaching vodka-linux-x86_64.tar.gz after v0.7.3, so the
# native Tauri launcher is built from the tagged source and paired with the
# Windows runtime (vodka.exe, shader-replace/, linux/) from the win64 zip, the
# same files upstream's linux/package.py puts in the tarball.

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "vodka";
  version = "0.9.0-rc.2";

  src = fetchFromGitHub {
    owner = "skuza-oss";
    repo = "vodka";
    tag = "v${finalAttrs.version}";
    hash = "sha256-xmweGCv82fOgn3NcJMI/avGwXoCnFk618bwWjMbX+Og=";
  };

  runtime = fetchzip {
    url = "https://github.com/skuza-oss/vodka/releases/download/v${finalAttrs.version}/vodka-win64.zip";
    stripRoot = false;
    hash = "sha256-KsMKukHqVCm8OiiaoqYE+OjIXz/fZ0I1sW5Lujwb3Lg=";
  };

  # Release identity stamped into vodka.exe (strings vodka.exe | grep VODKA-BUILD-ID).
  # The launcher only restores shader declarations for a runtime of its own build.
  buildId = "1066fa2b1815-20261221003853";
  sourceCommit = "1066fa2b18151d5fef750e64839d47a477320fbc";

  cargoRoot = "launcher/src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;
  cargoHash = "sha256-nCvuhp3zZXBUMUMSyaHEuon2RMu9j9EPSuw5eRqIz0E=";

  pnpmRoot = "launcher";
  # Upstream pins storeDir to .pnpm-store, which overrides the prefetched store.
  prePnpmInstall = ''
    sed -i '/^storeDir:/d' pnpm-workspace.yaml
  '';
  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src prePnpmInstall;
    sourceRoot = "${finalAttrs.src.name}/launcher";
    pnpm = pnpm_11;
    fetcherVersion = 5;
    hash = "sha256-KcgPiKa7k+b74VQs6NLkgkR9wS7WQK8rNkIR+5JYEoo=";
  };

  nativeBuildInputs = [ nodejs pnpm_11 pnpmConfigHook pkg-config ];
  buildInputs = [ gtk3 webkitgtk_4_1 libsoup_3 glib dbus cairo gdk-pixbuf ];

  env = {
    VODKA_BUILD_ID = finalAttrs.buildId;
    VODKA_SOURCE_COMMIT = finalAttrs.sourceCommit;
  };

  # Frontend first; tauri's custom-protocol feature embeds launcher/dist.
  preBuild = ''
    pnpm --dir launcher build
  '';

  # The tests expect a release build tree (target/shader-replace).
  doCheck = false;

  # The launcher finds vodka.exe, linux/ and shader-replace/ next to its own
  # executable and writes into that folder (shader compiler, runtimes), so the
  # tree is installed as-is and copied somewhere writable at run time (see the
  # jailed wrapper in flake.nix, which also sets the GTK/GIO environment).
  postInstall = ''
    dir=$out/share/vodka
    mkdir -p $dir/linux
    cp -r ${finalAttrs.runtime}/{vodka.exe,LICENSE,README.md,CHANGELOG.md,licenses,shader-replace} $dir/
    install -m755 ${finalAttrs.runtime}/linux/*.sh $dir/linux/
    install -m644 ${finalAttrs.runtime}/linux/README.md $dir/linux/
    mv $out/bin/larp-launcher $dir/vodka-launcher
    rmdir $out/bin
  '';

  meta = {
    description = "VODKA, an Xbox Series compatibility layer fork of larp (launcher built from source)";
    homepage = "https://github.com/skuza-oss/vodka";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ fromSource binaryNativeCode ];
  };
})
