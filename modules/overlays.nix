# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
{inputs, ...}: {
  nixpkgs.overlays = [
    #  Packages from the justaguylinux flake inputs (justaguy.dev/drew).
    #  Exposed through pkgs so modules consume pkgs.ghee / pkgs.butterpal
    #  instead of reaching into inputs.* directly.
    (final: prev: {
      ghee = inputs.ghee.packages.${final.stdenv.hostPlatform.system}.ghee;
      butterpal = inputs.butterpal.packages.${final.stdenv.hostPlatform.system}.butterpal;
    })

    # typescript-language-server 6.0.2 (used by nixvim/neovim) ships a stale
    # pnpm dependency hash in the pinned nixpkgs revision (7fd4004, Oct 11 2026):
    #   declared: sha256-MUSxDMlbG21KSesGdEvqa2kEpuVfLlXRUX1qV/FGsSo=
    #   actual:   sha256-xR/EF60lVBsITKgH7wCM2wHM46PFQevD51KfCENSUH4=
    # Upstream fixed this in NixOS/nixpkgs@ac7b1aa ("typescript-language-server:
    # fix pnpm hash"), but that commit is only on master and has not landed in
    # the nixos-unstable branch we track yet, so patch it locally for now.
    # TODO: remove this overlay once nixos-unstable contains ac7b1aa.
    (final: prev: {
      typescript-language-server = prev.typescript-language-server.overrideAttrs (old: {
        pnpmDeps = old.pnpmDeps.override {
          hash = "sha256-xR/EF60lVBsITKgH7wCM2wHM46PFQevD51KfCENSUH4=";
        };
      });
    })

    # mcat-unwrapped 0.6.7 fails since nixpkgs f4a03c0 (2026-11-07): the cargo
    # setup hook (cargoUseSystemLibs) now exports AWS_LC_SYS_USE_SYSTEM=1 and
    # RUSTONIG_SYSTEM_LIBONIG=1, but the package declares neither aws-lc,
    # oniguruma nor pkg-config (both build scripts discover the system library
    # via pkg-config), so aws-lc-sys and onig_sys panic. Supply all three.
    # TODO: remove once nixpkgs fixes mcat-unwrapped.
    (final: prev: {
      mcat-unwrapped = prev.mcat-unwrapped.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or []) ++ [final.pkg-config];
        buildInputs = (old.buildInputs or []) ++ [final.aws-lc final.oniguruma];
      });
    })

    # lstr 0.4.0 fails for the same reason since nixpkgs f4a03c0: the hook
    # exports LIBGIT2_NO_VENDOR=1, but the package only declares openssl, so
    # libgit2-sys finds no libgit2.pc and panics. Supply libgit2.
    # TODO: remove once nixpkgs fixes lstr.
    (final: prev: {
      lstr = prev.lstr.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or []) ++ [final.pkg-config];
        buildInputs = (old.buildInputs or []) ++ [final.libgit2];
      });
    })

    # nixpkgs e713fda (2026-11-29): hardware.sane now requires every extra
    # backend to set passthru.saneBackendNames, but brscan4 does not, so
    # evaluation of environment.etc fails. The package writes "brother4" to
    # its etc/sane.d/dll.conf, which is the backend name.
    # TODO: remove once nixpkgs sets saneBackendNames for brscan4.
    (final: prev: {
      brscan4 = prev.brscan4.overrideAttrs (old: {
        passthru = (old.passthru or {}) // {saneBackendNames = ["brother4"];};
      });
    })

    # nixpkgs cdaea04 (2026-12-24): python3Packages.flit-core is 4.2.0.
    # platformio-core pins marshmallow 3.26.1, whose pyproject.toml requires
    # flit_core<4, so pypaBuildPhase stops with "Unmet dependencies". Drop the
    # upper bound in the marshmallow of platformio only; the global marshmallow
    # (4.x, flit_core>=4) stays untouched and comes from the binary cache.
    # platformio-core calls python3.override with its own packageOverrides,
    # which replaces any packageOverrides given before; the wrapper composes
    # ours after the package's (marshmallow 3.26.1 plus the postPatch).
    # TODO: remove once nixpkgs fixes platformio-core.
    (final: prev: let
      relaxFlit = pyFinal: pyPrev: {
        marshmallow = pyPrev.marshmallow.overridePythonAttrs (old: {
          postPatch =
            (old.postPatch or "")
            + ''
              substituteInPlace pyproject.toml --replace-fail '"flit_core<4"' '"flit_core"'
            '';
        });
      };
      python3 =
        prev.python3
        // {
          override = args:
            prev.python3.override (args
              // {
                packageOverrides =
                  prev.lib.composeExtensions
                  (args.packageOverrides or (_: _: {}))
                  relaxFlit;
              });
        };
    in {
      platformio-core = prev.platformio-core.override {inherit python3;};
    })

    # npm-lockfile-fix 0.1.1 (build input of drawio) fails the new
    # pythonMetadataCheckPhase: setup.py still declares version 0.1.0.
    # TODO: remove once nixpkgs fixes npm-lockfile-fix.
    (final: prev: {
      npm-lockfile-fix = prev.npm-lockfile-fix.overridePythonAttrs (old: {
        postPatch =
          (old.postPatch or "")
          + ''
            substituteInPlace setup.py --replace-fail 'version="0.1.0"' 'version="${old.version}"'
          '';
      });
    })

    # pythonMetadataCheckPhase (nixpkgs cdaea04): ranger installs its metadata as
    # ranger-fm, glances 5.0.0.1 declares 5.0.0 in its metadata.
    # TODO: remove once nixpkgs fixes both packages.
    (final: prev: {
      ranger = prev.ranger.overridePythonAttrs {dontCheckPythonMetadata = true;};
      glances = prev.glances.overridePythonAttrs {dontCheckPythonMetadata = true;};
    })

    # gnustep-base 1.29.0 no longer configures (clang rejects
    # -fconstant-string-class). xarchiver pulls it in only through unar, its
    # fallback extractor; 7z, unzip and tar remain. emptyDirectory keeps the
    # wrapper's PATH entry harmless.
    # TODO: remove once nixpkgs fixes gnustep-base.
    (final: prev: {
      xarchiver = prev.xarchiver.override {unar = final.emptyDirectory;};
    })

    # python3.doc (pulled in by documentation.doc.enable through the "doc"
    # output): Sphinx 9.2 resolves html_search_scorer relative to the working
    # directory (source root), not to Doc/. Overriding python314 itself keeps
    # the interpreter derivation unchanged (passthru only), and python3 plus
    # every withPackages env refer to it.
    # TODO: remove once nixpkgs fixes the cpython doc build.
    (final: prev: {
      python314 = prev.python314.overrideAttrs (old: {
        passthru =
          old.passthru
          // {
            doc = old.passthru.doc.overrideAttrs {
              postPatch = ''
                substituteInPlace Doc/conf.py --replace-fail \
                  'html_search_scorer = "tools/static/search_scorer.js"' \
                  'html_search_scorer = "Doc/tools/static/search_scorer.js"'
              '';
            };
          };
      });
    })

    # mission-center 1.2.0 with cargo 1.100: the build-dir layout is now
    # build/<crate>/<hash>/out, so magpie's build.rs looks for nvtop in
    # build/magpie-platform-linux/native instead of build/native, where the
    # nixpkgs postPatch places it, and tries to download it. Copy it there too.
    # TODO: remove once nixpkgs adapts mission-center.
    (final: prev: {
      mission-center = prev.mission-center.overrideAttrs (old: {
        postPatch =
          old.postPatch
          + ''
            NATIVE=$NIX_BUILD_TOP/source/build/subprojects/magpie/src/debug/build
            mkdir -p "$NATIVE/magpie-platform-linux"
            cp -r "$NATIVE/native" "$NATIVE/magpie-platform-linux/native"
          '';
      });
    })
  ];
}
