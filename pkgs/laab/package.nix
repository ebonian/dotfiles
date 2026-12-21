# LAAB -- a LINE client built with Tauri on line-rs. Upstream
# (softnetics/laab) is macOS only; this builds the Linux port from
# ModzabazeR's `linux-port` branch. Not in nixpkgs, so it's packaged here in
# place of upstream's scripts/linux/install.sh (which needs mise + ~/.local).
#
# Called from pkgs.pinned.desktop (overlays/default.nix): the deps need a
# newer Rust than the 25.05 base has.
#
# To bump: point `rev` at the new branch head, set the three hashes to
# lib.fakeHash, then `just build` and paste each "got:" hash back in turn
# (src, then pnpmDeps, then cargoHash).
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
      # Memory: WebKit "document browser" cache model (see the patch).
      ./webkit-cache-model.patch
      # Loads ~/.config/laab/user.css into LAAB's pages (theming).
      ./user-css.patch
    ];

    # The font stack is macOS-only names then `sans-serif`, which here is
    # Noto Sans Thai -- no Latin glyphs. With <html lang="th"> WebKit's
    # per-glyph fallback for Latin then lands on FreeSerif (fontconfig:
    # `:charset=42:lang=th` -> FreeSerif). Name the Linux fonts explicitly so
    # Latin comes from Noto Sans and Thai from Noto Sans Thai.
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
      # nixpkgs' cargo setup hook makes these -sys crates link system libs
      # (AWS_LC_SYS_USE_SYSTEM, LIBSQLITE3_SYS_USE_PKG_CONFIG) instead of
      # building their bundled copies.
      aws-lc # rustls
      sqlcipher # rusqlite bundled-sqlcipher
    ];

    env.OPENSSL_NO_VENDOR = 1;

    # The tests want fixtures, a keyring and a display.
    doCheck = false;

    # Video send/thumbnails shell out to ffmpeg/ffprobe; the screen QR scan
    # to slurp + grim. They're looked up on PATH, so put them there.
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
