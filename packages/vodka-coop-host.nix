{ lib
, stdenv
, fetchurl
, fetchzip
, autoPatchelfHook
, zlib
, rustPlatform
, llvmPackages
, directx-shader-compiler
, windows
, patches ? [ ]
, buildId ? "4playerscoop"
}:

# VODKA's Windows host (vodka.exe) cross-compiled from Linux the way upstream's
# linux/build.sh does it (cargo-xwin, clang-cl, lld-link, llvm-lib, dxc), with
# the MSVC CRT and Windows SDK from nixpkgs' windows.sdk instead of cargo-xwin's
# download. `patches` apply to the VODKA source (4PlayersCoop's co-op patch),
# see vodka-coop.nix. The source comes from AlphaJack's backup, like vodka.nix.

let
  # rust-toolchain.toml pins 1.98.1 with the x86_64-pc-windows-msvc target;
  # nixpkgs' rustc has no std for it, so use the official dist components.
  rustVersion = "1.98.1";
  component = name: triple: hash: fetchurl {
    url = "https://static.rust-lang.org/dist/${name}-${rustVersion}-${triple}.tar.xz";
    inherit hash;
  };
  rust = stdenv.mkDerivation {
    pname = "rust-windows-msvc";
    version = rustVersion;
    srcs = [
      (component "rustc" "x86_64-unknown-linux-gnu" "sha256-6XTwNrKFZfN8DzvZLd76gJvuFsBPnc8Hue2W4Fqq98Q=")
      (component "cargo" "x86_64-unknown-linux-gnu" "sha256-6h3p+eIxB9l+4rQacsVS80BkpZPaUDeJIYOHruWfO6Q=")
      (component "rust-std" "x86_64-unknown-linux-gnu" "sha256-+j/0UBcqFsAmlEAwIwxQaZR6+TxyjZF5lx1E5eDPtWE=")
      (component "rust-std" "x86_64-pc-windows-msvc" "sha256-QnJ3ZKAaVNt0I+Q9sIqcgYQFZ5r2qaZ3Bo6M1Lg2EkI=")
    ];
    sourceRoot = ".";
    nativeBuildInputs = [ autoPatchelfHook ];
    buildInputs = [ zlib stdenv.cc.cc.lib ];
    dontBuild = true;
    installPhase = ''
      for c in */install.sh; do
        bash $c --prefix=$out --disable-ldconfig --without=rust-docs
      done
      rm -f $out/lib/rustlib/{install.log,uninstall.sh}
    '';
  };

  # cargo-xwin's clang-cl setup (its `/imsvc` includes and `-Lnative` paths),
  # with windows.sdk's layout. nixpkgs' fetch hash is stale (xwin still checks
  # every payload against the pinned manifest).
  sdk = windows.sdk.overrideAttrs (old: {
    src = old.src.overrideAttrs { outputHash = "sha256-LunjV2/FJQBNCb1dvkepGzCmH4c7JVAOmNM3tz6F0mk="; };
  });
  target = "x86_64-pc-windows-msvc";
  cflags = lib.concatStringsSep " " ([
    "--target=${target}"
    "-Wno-unused-command-line-argument"
    "-fuse-ld=lld-link"
  ] ++ map (d: "/imsvc${sdk}/${d}") [
    "crt/include"
    "sdk/include/ucrt"
    "sdk/include/um"
    "sdk/include/shared"
  ]);
  libdirs = map (d: "${sdk}/${d}/x64") [ "crt/lib" "sdk/lib/um" "sdk/lib/ucrt" ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "vodka-host";
  version = "0.9.2";

  src = fetchzip {
    url = "https://git.gtahub.st/AlphaJack/vodka_backup/releases/download/v${finalAttrs.version}/vodka-v${finalAttrs.version}-source.tar.gz";
    hash = "sha256-JdUUs+J0dh77teibZGROZ9xmuLH/kQAe7WWouK4sBjM=";
  };

  inherit patches;

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src;
    hash = "sha256-GSIXbfvsCug54PuEKVenRkwwrhv16ycrL07dToaL6yE=";
  };

  nativeBuildInputs = [
    rust
    rustPlatform.cargoSetupHook
    llvmPackages.clang-unwrapped
    llvmPackages.lld
    llvmPackages.llvm
    directx-shader-compiler
  ];

  env = {
    "CC_${target}" = "clang-cl";
    "CXX_${target}" = "clang-cl";
    "AR_${target}" = "llvm-lib";
    "CFLAGS_${target}" = cflags;
    "CXXFLAGS_${target}" = "${cflags} /EHsc";
    CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER = "lld-link";
    # As 4PlayersCoop's scripts/build-vodka.py (RUSTFLAGS only reaches the
    # target with --target, so build scripts stay native).
    RUSTFLAGS = lib.concatStringsSep " " ([ "-C target-cpu=x86-64-v3" ] ++ map (d: "-Lnative=${d}") libdirs);
    CARGO_PROFILE_RELEASE_LTO = "fat";
    CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "1";
    VODKA_BUILD_ID = buildId;
    DXC = lib.getExe' directx-shader-compiler "dxc";
  };

  buildPhase = ''
    runHook preBuild
    cargo build --frozen --release -p larp --target ${target}
    runHook postBuild
  '';

  # target/shader-replace (apps/larp/build.rs's dxc output) isn't kept: nixpkgs'
  # dxc builds different blobs than the release's, which vodka-coop.nix uses.
  installPhase = ''
    runHook preInstall
    install -Dm644 target/${target}/release/vodka.exe $out/bin/vodka.exe
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    grep -qa 'VODKA-BUILD-ID:${buildId};' $out/bin/vodka.exe
  '';

  dontFixup = true;

  meta = {
    description = "VODKA's Windows host, cross-compiled from source";
    homepage = "https://git.gtahub.st/AlphaJack/vodka_backup";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
  };
})
