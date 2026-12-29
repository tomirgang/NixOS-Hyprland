# lean-ctx: context compression for coding agents (crates.io, Apache-2.0)
{
  lib,
  rustPlatform,
  fetchCrate,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "lean-ctx";
  version = "3.12.31";

  src = fetchCrate {
    inherit (finalAttrs) pname version;
    hash = "sha256-gJGoOm6VUwvHESiE3yRk3hZKyyvX7xaeejZnj1Pokes=";
  };

  cargoHash = "sha256-EOcguXejv5+sLHpmhEyvhWNKdj3akCg0KSgfkU1Qqrw=";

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
