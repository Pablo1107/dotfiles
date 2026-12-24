{ lib
, stdenvNoCC
, fetchzip
, fetchurl
, cabextract
}:

# larp-more-better ships only Windows binaries: larp-launcher.exe and the
# engine in bin/. Both run through umu/GE-Proton (see the jailed wrapper in
# flake.nix). The engine imports d3dcompiler_47.dll, which on Windows comes
# with the system; Proton's builtin isn't enough, so Microsoft's (the same
# verified SDK copy VODKA's linux/setup.sh installs) goes next to it.

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "larp-more-better";
  version = "0.8.1";

  src = fetchzip {
    url = "https://github.com/larp-more-better/larp-more-better/releases/download/v${finalAttrs.version}/LarpMoreBetter-${finalAttrs.version}.zip";
    hash = "sha256-f91GavsnHGU+SjAVQxXuAIWjNvqc8E33wIMhLceCsI4=";
  };

  # Windows SDK x64 D3DCompiler_47 (VODKA linux/setup.sh --install-compiler).
  compilerCab = fetchurl {
    url = "https://download.microsoft.com/download/38ab8f6d-3676-4860-ae84-3361308b9d7f/KIT_BUNDLE_WINDOWSSDK_MEDIACREATION/Installers/61d57a7a82309cd161a854a6f4619e52.cab";
    hash = "sha256-2VHx7vwFFkPtKKC6i+6AQJe7nW5+4wnVwb4E+CcsBIY=";
  };
  compilerMember = "fil3585cb2ea5db13cc0838f8d06b5c9679";

  nativeBuildInputs = [ cabextract ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    dir=$out/share/larp-more-better
    mkdir -p $dir
    cp -r . $dir/
    cabextract -q -L -F ${finalAttrs.compilerMember} -d . ${finalAttrs.compilerCab}
    echo "3e56c1a0867aa04cbca948b3664fcac5d51275865cd044a45a3fd6ce636ee914  ${finalAttrs.compilerMember}" | sha256sum -c --quiet
    install -m644 ${finalAttrs.compilerMember} $dir/bin/d3dcompiler_47.dll
    runHook postInstall
  '';

  meta = {
    description = "larp-more-better, a larp fork with extra rendering and launcher features (upstream Windows release)";
    homepage = "https://github.com/larp-more-better/larp-more-better";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
