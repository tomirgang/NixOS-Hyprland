# kwm: dwm-like tiling window manager for river (river-window-management-v1).
# Not in nixpkgs (the attribute kwm there is an unrelated removed package).
# Built like nixpkgs' river: Zig dependencies through zig.fetchDeps; fetchAll
# also fetches the lazy dependencies fcft and pixman of the status bar.
# Master instead of the v0.3.0 tag: the tag needs Zig 0.16, master builds with
# the Zig 0.17 that river 0.5 uses as well.
#
# kwm spawns `kwim` by name at startup (src/kwm/context.zig), so kwim is put
# on kwm's PATH. User configuration: ~/.config/kwm/config.zon, which overrides
# only the keys it sets; reload with Super+Shift+R.
{
  lib,
  stdenv,
  fetchFromGitHub,
  fcft,
  kwim,
  libxkbcommon,
  makeWrapper,
  pixman,
  pkg-config,
  wayland,
  wayland-protocols,
  wayland-scanner,
  zig_0_17,
}: let
  zig = zig_0_17;
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "kwm";
    version = "0.3.0-unstable-2026-12-25";
    __structuredAttrs = true;
    strictDeps = true;

    src = fetchFromGitHub {
      owner = "kewuaa";
      repo = "kwm";
      rev = "ad495eefc65975d4cdb499a4531852e082371594";
      hash = "sha256-pSoAix046LaCqToMCPOCyVyGyWtI5ky5m+sRnFmpnMk=";
    };

    zigDeps = zig.fetchDeps {
      inherit (finalAttrs) src pname version;
      fetchAll = true;
      hash = "sha256-XoY5gM7cqEqAr/E6e9a/W2pQkvU8mqdL1HbMrjnQI4w=";
    };

    postConfigure = ''
      ln -s ${finalAttrs.zigDeps} "$ZIG_GLOBAL_CACHE_DIR/p"
    '';

    nativeBuildInputs = [makeWrapper pkg-config wayland-scanner zig];
    # wayland-scanner also here: zig-wayland reads its .pc (pkgdatadir)
    buildInputs = [fcft libxkbcommon pixman wayland wayland-protocols wayland-scanner];

    zigBuildFlags = ["-Dversion-string=${finalAttrs.version}"];

    postInstall = ''
      wrapProgram $out/bin/kwm --prefix PATH : ${lib.makeBinPath [kwim]}
    '';

    passthru.providedSessions = ["kwm"];

    meta = {
      description = "DWM-like dynamic tiling window manager for the river Wayland compositor";
      homepage = "https://github.com/kewuaa/kwm";
      license = lib.licenses.gpl3Only;
      mainProgram = "kwm";
      platforms = lib.platforms.linux;
    };
  })
