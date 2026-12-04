{
  lib,
  perl,
  rshim-user-space,
  mkUnpackScript,
  mlnx-ofed-src,
  ...
}:

# rshim 2.9 no longer ships bfb-install
(rshim-user-space.override { withBfbInstall = false; }).overrideAttrs (oldAttrs: {
  pname = "mlnx-rshim";
  inherit (mlnx-ofed-src) src version;

  unpackPhase = mkUnpackScript "rshim";

  # Remove patches that may not apply to MLNX version
  patches = [ ];

  prePatch = "";

  buildInputs = oldAttrs.buildInputs ++ [ perl ];

  installPhase = oldAttrs.installPhase + ''
    cp -a scripts/bf-reg "$out"/bin/
  '';

  meta = oldAttrs.meta // {
    description = "(Mellanox variant) ${oldAttrs.meta.description}";
    maintainers = with lib.maintainers; [ codgician ];
  };
})
