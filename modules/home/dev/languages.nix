{pkgs, ...}: let
  inherit (pkgs.pinned) unstable dev;
in {
  home.packages = with pkgs; [
    unstable.cargo
    unstable.rustc
    unstable.rust-analyzer
    (pkgs.python3.withPackages (python-pkgs:
      with python-pkgs; [
        pandas
        numpy
        requests
      ]))
    lua
    nodejs_22
    dev.bun
  ];
}
