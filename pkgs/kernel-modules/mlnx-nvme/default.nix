{
  lib,
  stdenv,
  kernel,
  kernelModuleMakeFlags,
  kernelModuleInstallFlags,
  mkUnpackScript,
  bash,
  mlnx-ofed-kernel,
  mlnx-ofed-src,
  ...
}:
let
  kernelDir = "${kernel.dev}/lib/modules/${kernelVersion}";
  kernelVersion = kernel.modDirVersion;
  mlnxOfedKernel = mlnx-ofed-kernel.override {
    inherit kernel kernelModuleMakeFlags;
    copySource = true;
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "mlnx-nvme";
  inherit (mlnx-ofed-src) src version;

  unpackPhase = mkUnpackScript finalAttrs.pname;

  nativeBuildInputs = kernel.moduleBuildDependencies;

  postPatch = ''
    substituteInPlace ./makefile \
      --replace-fail '/bin/ls' 'ls' \
      --replace-fail '/bin/bash' '${lib.getExe bash}'
    patchShebangs .
  ''
  # Linux 6.18.57 backported the sockaddr_unsized kernel_bind() signature but
  # kept kernel_connect() on sockaddr, so the HAVE_SOCKADDR_UNSIZED compat probe
  # (which requires both) misses it. 6.18.61 reverted the backport.
  +
    lib.optionalString
      (lib.versionAtLeast kernelVersion "6.18.57" && lib.versionOlder kernelVersion "6.18.61")
      ''
        patch -p1 < ${./kernel-bind-sockaddr-unsized.patch}
      '';

  enableParallelBuilding = true;

  # Fix GCC 14 build on Aarch64 platforms
  # from incompatible pointer type [-Wincompatible-pointer-types
  env.NIX_CFLAGS_COMPILE = lib.optionalString (stdenv.hostPlatform.isAarch64) "-Wno-error=incompatible-pointer-types";

  makeFlags = kernelModuleMakeFlags ++ [
    "OFA_DIR=${mlnxOfedKernel}/src/ofa_kernel/${kernelVersion}"
    "K_BUILD=${kernelDir}/build"
  ];

  installFlags = kernelModuleInstallFlags;

  meta = with lib; {
    description = "Mellanox virtiofs kernel module";
    platforms = platforms.linux;
    maintainers = with maintainers; [ codgician ];
  };
})
