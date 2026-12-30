{ lib
, stdenv
, kernel
, git
  # PengVIn's source (packages/pengvin.nix's src): its patches and build script
, src
}:

# PengVIn's patched Nouveau, which NVK on an NVIDIA card wants (`pengvin driver
# nouveau --patched` builds the same module into /var/lib/pengvin/nouveau).
# Built with upstream's own build-nouveau.sh, so the module's version is the
# hash of the patches, which PengVIn compares with its own
# (/sys/module/nouveau/version). The patches apply to Linux 7.2, 7.3 and 7.4.

stdenv.mkDerivation {
  pname = "pengvin-nouveau";
  version = "${kernel.version}-${src.rev or "unknown"}";

  # Only the parts of the kernel's source the module is made from
  dontUnpack = true;
  preBuild = ''
    tar -xf ${kernel.src} --strip-components=1 --one-top-level=linux --wildcards \
      '*/drivers/gpu/drm/nouveau' '*/include/uapi/drm/nouveau_drm.h'
  '';

  nativeBuildInputs = kernel.moduleBuildDependencies ++ [ git ];

  buildPhase = ''
    runHook preBuild
    mkdir -p $out/lib/modules/${kernel.modDirVersion}/updates
    bash ${src}/patches/nvidia/build-nouveau.sh linux \
      $out/lib/modules/${kernel.modDirVersion}/updates/nouveau.ko \
      ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
      $NIX_BUILD_CORES
    runHook postBuild
  '';

  dontInstall = true;

  meta = {
    description = "PengVIn's patched Nouveau module (for NVK on NVIDIA cards)";
    platforms = [ "x86_64-linux" ];
    license = lib.licenses.gpl2Only;
  };
}
