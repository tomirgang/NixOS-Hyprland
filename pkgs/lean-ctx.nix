# lean-ctx: context compression for coding agents (crates.io, Apache-2.0)
{
  lib,
  rustPlatform,
  fetchCrate,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "lean-ctx";
  version = "3.12.29";

  src = fetchCrate {
    inherit (finalAttrs) pname version;
    hash = "sha256-1BcpbQ63oKkVvfL2ohP+VWPBVH6DBvw/Xji8XfqYipI=";
  };

  cargoHash = "sha256-iMEKMMf6cXYoZBvuK3vHvl6XWZo91U2WBNWK/vrqDXk=";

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
