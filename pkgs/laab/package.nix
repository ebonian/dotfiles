# LAAB (Tauri LINE client): Linux port from ModzabazeR's `linux-port` branch; not in nixpkgs.
# Bump: new `rev`, set the three hashes to lib.fakeHash, `just build`, paste each "got:" hash.
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  cargo-tauri,
  nodejs,
  pnpm_10,
  fetchPnpmDeps,
  pnpmConfigHook,
  pkg-config,
  wrapGAppsHook3,
  glib-networking,
  libsoup_3,
  openssl,
  webkitgtk_4_1,
  libheif,
  aws-lc,
  sqlcipher,
  ffmpeg,
  grim,
  slurp,
}: let
  pnpm = pnpm_10; # the lockfile is v9, which pnpm 10 reads fine
in
  rustPlatform.buildRustPackage (finalAttrs: {
    pname = "laab";
    version = "0.5.4-unstable-2026-12-18";

    src = fetchFromGitHub {
      owner = "ModzabazeR";
      repo = "laab";
      rev = "fceab1a8f8487e5158f5bbb915b8df8da440dd2e"; # linux-port
      hash = "sha256-ReFFTTN/3UYqPsPj8qup0RKLjCz68tAptLvWjh+sQuk=";
    };

    pnpmRoot = "desktop";
    pnpmDeps = fetchPnpmDeps {
      inherit (finalAttrs) pname version src;
      inherit pnpm;
      postPatch = "cd ${finalAttrs.pnpmRoot}";
      fetcherVersion = 5;
      hash = "sha256-sUzR5hRx8wv74d3BojMM5apSJJwmJmInalrYX6nHKcY=";
    };

    patches = [
      # Lower WebKit memory use ("document browser" cache model).
      ./webkit-cache-model.patch
      # Loads ~/.config/laab/user.css into LAAB's pages (theming).
      ./user-css.patch
    ];

    # The `sans-serif` fallback is Noto Sans Thai (no Latin), so Latin text fell back to
    # FreeSerif; name the Linux fonts explicitly.
    postPatch = ''
      substituteInPlace desktop/src/index.css \
        --replace-fail '"Thonburi", sans-serif;' '"Thonburi", "Noto Sans", "Noto Sans Thai", sans-serif;'
    '';

    cargoRoot = "desktop/src-tauri";
    buildAndTestSubdir = finalAttrs.cargoRoot;
    cargoHash = "sha256-tzMdeCou31TiL8KiOytBXF1oK1iCyrulH4CGS54GjTs=";

    nativeBuildInputs = [
      cargo-tauri.hook
      nodejs
      pnpmConfigHook
      pnpm
      pkg-config
      wrapGAppsHook3
    ];

    buildInputs = [
      glib-networking
      libsoup_3
      openssl
      webkitgtk_4_1
      libheif
      # The cargo setup hook makes these -sys crates link system libs instead of bundled copies.
      aws-lc # rustls
      sqlcipher # rusqlite bundled-sqlcipher
    ];

    env.OPENSSL_NO_VENDOR = 1;

    # The tests want fixtures, a keyring and a display.
    doCheck = false;

    # ffmpeg (video) and slurp + grim (screen QR scan) are looked up on PATH.
    preFixup = ''
      gappsWrapperArgs+=(--prefix PATH : ${lib.makeBinPath [ffmpeg grim slurp]})
    '';

    meta = {
      description = "LINE client for the desktop, built with Tauri on line-rs (Linux port)";
      homepage = "https://github.com/ModzabazeR/laab/tree/linux-port";
      license = lib.licenses.gpl3Plus;
      platforms = ["x86_64-linux"];
      mainProgram = "laab";
    };
  })
