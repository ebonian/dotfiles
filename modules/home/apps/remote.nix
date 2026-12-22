{
  config,
  pkgs,
  ...
}: let
  inherit (pkgs.pinned) unstable;
in {
  home.packages = with pkgs; [
    remmina
    realvnc-vnc-viewer
    moonlight-qt
    unstable.trayscale
  ];

  # Seeded once for sharp scaled RDP (GDK_INTERP_HYPER = 3). Remmina rewrites the file on exit,
  # so never overwrite it.
  home.activation.remminaPref = config.lib.dag.entryAfter ["writeBoundary"] ''
    if [ ! -e "$HOME/.config/remmina/remmina.pref" ]; then
      run ${pkgs.coreutils}/bin/install -m 0644 -D \
        ${pkgs.writeText "remmina.pref" ''
      [remmina_pref]
      scale_quality=3
    ''} \
        "$HOME/.config/remmina/remmina.pref"
    fi
  '';
}
