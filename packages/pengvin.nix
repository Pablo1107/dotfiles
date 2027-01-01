{ lib
, stdenv
, fetchgit
, fetchurl
, autoPatchelfHook
, aws-lc
, makeRustPlatform
, makeWrapper
, zlib
, git
, glslang
, pkg-config
, sqlite
, zstd
, pkgs
  # The Nightly channel: the delegate's refs/heads/unstable (install.sh --unstable).
, nightly ? false
}:

# PengVIn is source-only and shared over Radicle. This follows upstream's own
# flake.nix (the `pengvin` package: the launcher build, wrapped with what
# `pengvin setup`/`pengvin run` start by name), with nixpkgs' inputs instead of
# rust-overlay. The rev is the delegate's signed refs/heads/main (stable) or
# refs/heads/unstable (Nightly); the git endpoint is any seed's (radicle-httpd
# serves /<rid>.git).

let
  pname = if nightly then "pengvin-nightly" else "pengvin";
  rid = "z2K8fticzSEZb5PF9YDFk2GHY3V3b";
  channel = if nightly then {
    # Cargo.toml's workspace version, and the commit date.
    version = "0.3.3-unstable-2026-12-31";
    rev = "1188c08fb99caebf284a2c0707f519e188a2c83e";
    hash = "sha256-ExOD66avdZfXj4/qK60h9K/zkyi75Iv+yLIebJtW6FY=";
  } else {
    version = "0.3.3";
    rev = "868b0c824a88fde6517187d9b02a0397a2e3ffbc";
    hash = "sha256-n789cvslCxldicGaVO4IELAYph62Z7TET1Qqna0jl5E=";
  };
  inherit (channel) version rev;

  src = fetchgit {
    url = "https://oak.radicle.garden/${rid}.git";
    inherit (channel) rev hash;
  };

  # rust-toolchain.toml pins 1.100.1 (rust-version 1.100), newer than nixpkgs'
  # rustc, so use the official dist components.
  rustVersion = "1.100.1";
  component = name: hash: fetchurl {
    url = "https://static.rust-lang.org/dist/${name}-${rustVersion}-x86_64-unknown-linux-gnu.tar.xz";
    inherit hash;
  };
  rust = stdenv.mkDerivation {
    pname = "rust-bin";
    version = rustVersion;
    srcs = [
      (component "rustc" "sha256-6Ojwp52iOnUmrqNPLaWeluqPUeTvXlo4MfcfQeY6SV4=")
      (component "cargo" "sha256-8KgffqLjI46F+ts7n1vAMRHtNoaXoE3TUFZ/btg21jg=")
      (component "rust-std" "sha256-J8b/jOfWqWjcmMdODCFKkqHnth18KwJxiQQLxkmkvcE=")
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
    # buildRustPackage reads these from rustc.
    passthru = {
      targetPlatforms = [ "x86_64-linux" ];
      badTargetPlatforms = [ ];
    };
  };
  rustPlatform = makeRustPlatform { cargo = rust; rustc = rust; };

  cargoDeps = rustPlatform.importCargoLock { lockFile = "${src}/Cargo.lock"; };

  # `pengvin setup` builds its experiments with cargo against the vendored crates.
  experimentRust = pkgs.symlinkJoin {
    name = "pengvin-rust";
    paths = [ rust ];
    postBuild = ''
      mkdir -p $out/etc/pengvin
      substitute ${cargoDeps}/.cargo/config.toml $out/etc/pengvin/cargo.toml \
        --replace-fail '"cargo-vendor-dir"' '"${cargoDeps}"'
    '';
  };

  # What `pengvin setup` builds patched RADV (and NVK) against (apps/pengvin/src/setup/mesa.rs).
  mesaLibs = with pkgs; [
    elfutils expat libdrm libx11 libxau libxcb libxdmcp libxext libxrandr libxrender
    libxshmfence systemd wayland wayland-protocols wayland-scanner xorgproto zlib zstd
  ];
  # AMD Ray Regeneration's denoiser (apps/pengvin/src/setup/rr.rs).
  rrLibs = with pkgs; [ vulkan-headers vulkan-loader ];
  # Nightly builds NVK too (driver.vulkan = "nvk", beside NVIDIA's own driver):
  # upstream's `nvk` package, which adds its shader compiler's build tools.
  nvkLibs = with pkgs; [
    llvmPackages.libclang llvmPackages.llvm spirv-llvm-translator spirv-tools
  ];
  # Mesa looks for Clang in the library directory llvm-config names. nixpkgs keeps the two apart.
  llvmAndClang = pkgs.symlinkJoin {
    name = "llvm-and-clang";
    paths = map lib.getLib [ pkgs.llvmPackages.llvm pkgs.llvmPackages.libclang ];
  };
  llvmConfig = pkgs.writeShellScriptBin "llvm-config" ''
    [ "$*" = --libdir ] && exec echo ${llvmAndClang}/lib
    exec ${lib.getDev pkgs.llvmPackages.llvm}/bin/llvm-config "$@"
  '';
  nvkTools = [ llvmConfig pkgs.rust-bindgen pkgs.rust-cbindgen ];
  pythonWithNumpy = pkgs.python3.withPackages (ps: [ ps.numpy ]);
  # What `pengvin setup` and `pengvin run` start by name.
  runtimeTools = with pkgs; [
    experimentRust _7zz bash binutils bison bubblewrap cmake coreutils curl flex gcc
    git glslang gnumake gnutar gzip ninja patch pkg-config systemd unzip wayland-scanner
    # Not in upstream's list (it counts on the host's): tar -xJf of NVIDIA's DLSS .deb.
    xz
  ];
  # Opened by name at run time: the Vulkan loader, the window system, audio. NVIDIA's
  # libnvidia-ngx.so.1 (DLSS on NVIDIA's driver) too, which NixOS keeps in
  # /run/opengl-driver/lib, outside the loader's search path (suffixed below).
  runLibs = with pkgs; [
    alsa-lib dbus fontconfig libglvnd libopus libpulseaudio libx11 libxcb libxcursor libxi
    libxkbcommon libxrandr pipewire vulkan-loader wayland
  ];
  mesaRunpath = "-Wl,-rpath,${lib.makeLibraryPath mesaLibs}";
  pkgConfigPath' = libs: lib.concatMapStringsSep ":"
    (dir: lib.makeSearchPathOutput "dev" dir libs)
    [ "lib/pkgconfig" "share/pkgconfig" ];
  pkgConfigPath = pkgConfigPath' (mesaLibs ++ rrLibs);
in
rustPlatform.buildRustPackage {
  inherit pname version src cargoDeps;

  # Without .git, build.rs reads the commit it reports from .snapshot.
  postPatch = "printf %s ${rev} > .snapshot";

  cargoBuildFlags = [ "-p" "pengvin" "--no-default-features" "--features" "launcher" ];
  doCheck = false;

  # .cargo/config.toml asks for target-cpu=native; upstream's release uses x86-64-v3.
  env.RUSTFLAGS = "-C target-cpu=x86-64-v3";

  # nixpkgs' cargo hook sets AWS_LC_SYS_USE_SYSTEM=1, so aws-lc-sys links nixpkgs' AWS-LC.
  buildInputs = [ aws-lc sqlite zstd stdenv.cc.cc.lib ];
  # The dist rustc's links get no RUNPATH (nixpkgs' rustc wrapper adds it).
  nativeBuildInputs = [ autoPatchelfHook git glslang makeWrapper pkg-config ];

  postInstall = ''
    wrapProgram $out/bin/pengvin \
      --prefix PATH : ${pythonWithNumpy}/bin \
      --suffix PATH : ${lib.makeBinPath runtimeTools} \
      --suffix PKG_CONFIG_PATH : ${pkgConfigPath} \
      --suffix CPATH : ${lib.makeSearchPathOutput "dev" "include" (mesaLibs ++ rrLibs)} \
      --suffix LIBRARY_PATH : ${lib.makeLibraryPath (mesaLibs ++ rrLibs)} \
      --suffix CMAKE_PREFIX_PATH : ${lib.concatMapStringsSep ":" toString rrLibs} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runLibs} \
      --suffix LD_LIBRARY_PATH : /run/opengl-driver/lib \
      --prefix LDFLAGS " " "${mesaRunpath}" \
      ${lib.optionalString nightly (lib.escapeShellArgs [
        "--prefix" "PATH" ":" (lib.makeBinPath nvkTools)
        "--suffix" "PKG_CONFIG_PATH" ":" (pkgConfigPath' nvkLibs)
        "--suffix" "CPATH" ":" (lib.makeSearchPathOutput "dev" "include" nvkLibs)
      ])}
  '';

  passthru = { inherit rid rev; };

  meta = {
    description = "PengVIn${lib.optionalString nightly " Nightly"}, an Xbox Series title runner for Linux over patched RADV (built from source)";
    homepage = "https://radicle.network/nodes/oak.radicle.garden/rad:${rid}";
    license = lib.licenses.gpl3Plus;
    mainProgram = "pengvin";
    platforms = [ "x86_64-linux" ];
  };
}
