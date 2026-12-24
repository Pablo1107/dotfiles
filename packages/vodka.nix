{ lib
, stdenv
, fetchzip
, autoPatchelfHook
, gtk3
, webkitgtk_4_1
, libsoup_3
, glib
, dbus
, cairo
, gdk-pixbuf
}:

# The GitHub repository is offline; AlphaJack's backup on git.gtahub.st mirrors
# the release assets, checked against upstream's SHA256SUMS.txt.

stdenv.mkDerivation (finalAttrs: {
  pname = "vodka";
  version = "0.9.2";

  src = fetchzip {
    url = "https://git.gtahub.st/AlphaJack/vodka_backup/releases/download/v${finalAttrs.version}/vodka-linux-x86_64.tar.gz";
    hash = "sha256-ivSMI1pXvblSslLZk5vsUEMuvE0C/p/KZ5mIidpsiYU=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ gtk3 webkitgtk_4_1 libsoup_3 glib dbus cairo gdk-pixbuf ];

  # The launcher finds vodka.exe, linux/ and shader-replace/ next to its own
  # executable and writes into that folder (shader compiler, runtimes), so the
  # tree is installed as-is and copied somewhere writable at run time (see the
  # jailed wrapper in flake.nix, which also sets the GTK/GIO environment).
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share
    cp -r . $out/share/vodka
    runHook postInstall
  '';

  meta = {
    description = "VODKA, an Xbox Series compatibility layer fork of larp (upstream Linux release)";
    homepage = "https://git.gtahub.st/AlphaJack/vodka_backup";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
