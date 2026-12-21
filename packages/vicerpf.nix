{ stdenv
, lib
, fetchurl
, autoPatchelfHook
}:

stdenv.mkDerivation rec {
  pname = "vicerpf";
  version = "0.3.3";

  # The hash matches the release's SHA256SUMS.
  src = fetchurl {
    url = "https://github.com/0x000NULL/vicerpf/releases/download/v${version}/vicerpf-v${version}-linux-x64.tar.gz";
    hash = "sha256-qsabZ/AznUmNLQs/jh0KKpS1H8Si+rS6YvqmDwMPjHw=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];

  installPhase = ''
    install -Dm755 vicerpf $out/bin/vicerpf
    install -Dm444 LICENSE $out/share/licenses/vicerpf/LICENSE
  '';

  meta = {
    description = "Reads GTA VI RPF archives";
    homepage = "https://github.com/0x000NULL/vicerpf";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "vicerpf";
  };
}
