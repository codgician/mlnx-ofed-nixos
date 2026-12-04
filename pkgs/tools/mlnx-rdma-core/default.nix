{
  lib,
  pandoc,
  rdma-core,
  mkUnpackScript,
  mlnx-ofed-src,
  ...
}:

rdma-core.overrideAttrs (oldAttrs: {
  pname = "mlnx-rdma-core";
  inherit (mlnx-ofed-src) src version;

  unpackPhase = mkUnpackScript "rdma-core";

  # Remove patches that may not apply to MLNX version
  patches = [ ];

  # The MLNX tarball lacks the pre-built man pages of upstream release tarballs
  nativeBuildInputs = oldAttrs.nativeBuildInputs ++ [ pandoc ];

  cmakeFlags =
    builtins.filter (flag: !(lib.hasPrefix "-DSYSUSERS_DIR=" flag)) oldAttrs.cmakeFlags
    ++ [ "-DSYSUSERS_DIR=${builtins.placeholder "out"}/lib/sysusers.d" ];

  meta =
    with lib;
    oldAttrs.meta
    // {
      description = "(Mellanox variant) ${oldAttrs.meta.description}";
      maintainers = with maintainers; [ codgician ];
    };
})
