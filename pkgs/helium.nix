# Helium browser (https://helium.computer) -- privacy-focused, ungoogled-chromium
# based. Not in nixpkgs, so this wraps the upstream x86_64 AppImage.
#
# To bump: change `version`, then
#   nix store prefetch-file --json <url> | jq -r .hash
# and paste the result into `hash`.
{
  lib,
  appimageTools,
  fetchurl,
}: let
  pname = "helium";
  version = "0.22.7.1";

  src = fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-x86_64.AppImage";
    hash = "sha256-3j75w3LG5p3eQM7SW8eG/z0/HmMDjElBF4wHDYqscD8=";
  };

  contents = appimageTools.extract {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      install -Dm444 ${contents}/helium.desktop -t $out/share/applications
      install -Dm444 ${contents}/usr/share/icons/hicolor/256x256/apps/helium.png \
        -t $out/share/icons/hicolor/256x256/apps
    '';

    meta = {
      description = "Private, fast, and honest web browser based on ungoogled-chromium";
      homepage = "https://helium.computer";
      license = lib.licenses.gpl3Only;
      platforms = ["x86_64-linux"];
      mainProgram = "helium";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  }
