# Databases, API clients, hardware/serial tools and cloud CLIs.
{pkgs, ...}: let
  inherit (pkgs.pinned) unstable dev;
in {
  home.packages = with pkgs; [
    dev.gh
    dev.dbeaver-bin
    dev.bruno
    dev.devtoolbox
    dev.arduino-ide
    unstable.mongodb-compass
    unstable.postgresql_18
    unstable.cutecom

    google-cloud-sdk
    google-cloud-sql-proxy
    firebase-tools
  ];
}
