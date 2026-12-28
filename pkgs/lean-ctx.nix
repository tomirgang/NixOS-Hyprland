# lean-ctx: context compression for coding agents (crates.io, Apache-2.0)
{
  lib,
  rustPlatform,
  fetchCrate,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "lean-ctx";
  version = "3.12.30";

  src = fetchCrate {
    inherit (finalAttrs) pname version;
    hash = "sha256-dDyuI8djhJ/yBafXuZj+c/AQx5b5QVh7fM3mbKoVLNY=";
  };

  cargoHash = "sha256-E753xCPO/Sfit+O4hn7ZshLZS+PIiB7/pqvMcfHGVdE=";

  # Since nixpkgs f4a03c0 the cargo setup hook forces *-sys crates onto system
  # libraries (zstd, aws-lc, a sentinel JEMALLOC_OVERRIDE). lean-ctx needs the
  # vendored, symbol-prefixed jemalloc, so keep the vendored build as before.
  dontCargoUseSystemLibs = true;

  doCheck = false; # tests need network and a writable home

  meta = {
    description = "Context compression for coding agents";
    homepage = "https://github.com/yvgude/lean-ctx";
    license = lib.licenses.asl20;
    mainProgram = "lean-ctx";
  };
})
