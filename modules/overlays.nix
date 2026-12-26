# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
{inputs, ...}: {
  nixpkgs.overlays = [
    (final: prev: {
      waybar-weather = final.callPackage ../pkgs/waybar-weather.nix {};
    })

    #  Packages from the justaguylinux flake inputs (justaguy.dev/drew).
    #  Exposed through pkgs so modules consume pkgs.ghee / pkgs.butterpal
    #  instead of reaching into inputs.* directly.
    #  nixpkgs' default clang is now 23. gnustep-base 1.29.0 does not build
    #  with clang 22+ (the -fconstant-string-class test and __block ivars
    #  are hard errors now). Build it with clang 21 until nixpkgs ships a
    #  fix (https://github.com/NixOS/nixpkgs/issues/607173).
    (final: prev: {
      gnustep-base = prev.gnustep-base.override {
        clangStdenv = prev.llvmPackages_21.stdenv;
      };
    })

    #  mission-center 1.2.0's magpie build script looks for the bundled nvtop
    #  source in $OUT_DIR/../../native, which resolves to
    #  build/subprojects/magpie/src/debug/build/magpie-platform-linux/native.
    #  nixpkgs' postPatch copies it to build/.../debug/build/native instead,
    #  so the build script tries to download nvtop and fails without network.
    #  Point postPatch at the directory the build script expects.
    (final: prev: {
      mission-center = prev.mission-center.overrideAttrs (old: {
        postPatch =
          builtins.replaceStrings
          ["$SRC_DIR/build/subprojects/magpie/src/debug/build/native/nvtop-src"]
          ["$SRC_DIR/build/subprojects/magpie/src/debug/build/magpie-platform-linux/native/nvtop-src"]
          old.postPatch;
      });
    })

    #  Sphinx reads html_search_scorer with open() relative to the current
    #  directory, but the option is documented as relative to the config
    #  directory. CPython 3.14.11 sets it in Doc/conf.py, and nixpkgs'
    #  sphinxHook runs sphinx-build from the source root, so the build fails
    #  to find Doc/tools/static/search_scorer.js. Resolve it against confdir
    #  as the documentation says (NixOS/nixpkgs#607229).
    (final: prev: {
      pythonPackagesExtensions =
        prev.pythonPackagesExtensions
        ++ [
          (pythonFinal: pythonPrev: {
            sphinx = pythonPrev.sphinx.overrideAttrs (old: {
              postPatch =
                (old.postPatch or "")
                + ''
                  substituteInPlace sphinx/builders/html/__init__.py \
                    --replace-fail "                self.config.html_search_scorer," \
                      "                str(self.confdir / self.config.html_search_scorer) if self.config.html_search_scorer else \"\","
                '';
            });

            #  tests/test_regr1.py::TestIssue39Regr::test_issue39_regression
            #  sets a 5 second SIGALRM for 20 loop creates and deadlocks
            #  under build load (Debian bug #1124510 raised the alarm time
            #  for the same reason). Skip this timing test in nix builds.
            uvloop = pythonPrev.uvloop.overrideAttrs (old: {
              disabledTestPaths =
                (old.disabledTestPaths or [])
                ++ [
                  "tests/test_regr1.py::TestIssue39Regr::test_issue39_regression"
                ];
            });
          })
        ];
    })

    #  openvswitch 4.0.1's testsuite has timing-sensitive tests (ALB dry
    #  run, PMD auto load balance) that time out in the Nix build sandbox.
    #  Open vSwitch is not used here; it is only pulled in by Xen through
    #  libvirt. Skip the test suite, like nixpkgs' own openvswitch system
    #  test does (tests.nix sets doCheck = false).
    (final: prev: {
      openvswitch = prev.openvswitch.overrideAttrs {
        doCheck = false;
      };
    })

    #  i3 is not used on this Hyprland system. It is only pulled in by
    #  nwg-displays through python3.14-i3ipc. Its test 289-ipc-shutdown-event
    #  calls git, which the build sandbox does not provide, so the test suite
    #  fails. Skip the tests like the openvswitch entry above.
    (final: prev: {
      i3 = prev.i3.overrideAttrs {
        doCheck = false;
      };
    })

    (final: prev: {
      ghee = inputs.ghee.packages.${final.stdenv.hostPlatform.system}.ghee;
      butterpal = inputs.butterpal.packages.${final.stdenv.hostPlatform.system}.butterpal;
      butterpdf = inputs.butterpdf.packages.${final.stdenv.hostPlatform.system}.butterpdf;
    })

    #  nixpkgs 26.11 made rustPlatform.cargoSetupHook export
    #  ZSTD_SYS_USE_PKG_CONFIG, AWS_LC_SYS_USE_SYSTEM, OPENSSL_NO_VENDOR and
    #  friends for every Rust build (release note rl-2611). A package that does
    #  not add pkg-config plus the matching system library to its build inputs
    #  then dies in a crate's build script ("AWS_LC_SYS_USE_SYSTEM=1 requires a
    #  system-installed AWS-LC") even though it built fine while the crates
    #  vendored their own copies. dontCargoUseSystemLibs is the opt-out: it
    #  skips cargoUseSystemLibs for this package, so the crates build bundled
    #  again. Drop an entry once nixpkgs fixes the package upstream.
    #(final: prev: {
    #  mcat-unwrapped = prev.mcat-unwrapped.overrideAttrs { dontCargoUseSystemLibs = true; };
    #  #  mcat is a makeWrapper script with the unwrapped store path baked in, so
    #  it needs rebuilding against the patched package too.
    #  mcat = prev.mcat.override { mcat-unwrapped = final.mcat-unwrapped; };
    #})
  ];
}
