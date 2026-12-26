# kwim: input device manager for river (river-input-management-v1,
# river-libinput-config-v1, river-xkb-config-v1). kwm starts it at session
# start; it applies keyboard layout, repeat rate and touchpad settings from
# ~/.config/kwim/config.zon. Not in nixpkgs. Built like nixpkgs' river: Zig
# dependencies through zig.fetchDeps, so no generated deps file is needed.
# Master instead of the v0.2.0 tag: the tag needs Zig 0.16, master builds with
# the Zig 0.17 that river 0.5 uses as well.
{
  lib,
  stdenv,
  fetchFromGitHub,
  libxkbcommon,
  pkg-config,
  wayland,
  wayland-protocols,
  wayland-scanner,
  zig_0_17,
}: let
  zig = zig_0_17;
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "kwim";
    # nix-update --version=branch names it after the newest tag (v0.2.0), not
    # after build.zig.zon (0.2.1-dev); kept in that form so frame-update does
    # not rewrite it on every run.
    version = "0.2.0-unstable-2026-11-06";
    __structuredAttrs = true;
    strictDeps = true;

    src = fetchFromGitHub {
      owner = "kewuaa";
      repo = "kwim";
      rev = "a802d2d021e13709b2c130088510bfef5e902659";
      hash = "sha256-oXuN4JCsnLwaHuJMTQadNcDOy/0RJYrBl+fmelr/qcs=";
    };

    zigDeps = zig.fetchDeps {
      inherit (finalAttrs) src pname version;
      fetchAll = true;
      hash = "sha256-nQuhJYmvA/gKAS2JaogVo0/8miD/6t2EUj26xVsST3E=";
    };

    postConfigure = ''
      ln -s ${finalAttrs.zigDeps} "$ZIG_GLOBAL_CACHE_DIR/p"
    '';

    nativeBuildInputs = [pkg-config wayland-scanner zig];
    # wayland-scanner also here: zig-wayland reads its .pc (pkgdatadir)
    buildInputs = [libxkbcommon wayland wayland-protocols wayland-scanner];

    # build.zig derives "-dev" versions from `git describe`, the source has no .git
    zigBuildFlags = ["-Dversion-string=${finalAttrs.version}"];

    meta = {
      description = "Input device manager for the river Wayland compositor";
      homepage = "https://github.com/kewuaa/kwim";
      license = lib.licenses.gpl3Only;
      mainProgram = "kwim";
      platforms = lib.platforms.linux;
    };
  })
