{pkgs, ...}: let
  inherit (pkgs.pinned) unstable dev claude codex;

  # uv/uvx for claude-mem's chroma-mcp: use the nix python (downloaded ones can't run on NixOS)
  # and give its manylinux wheels libstdc++/zlib. LD_LIBRARY_PATH is scoped to this wrapper,
  # never exported, so the system ssh keeps working.
  uvForChroma = pkgs.symlinkJoin {
    name = "uv-chroma-wrapped";
    paths = [unstable.uv];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      for prog in uv uvx; do
        wrapProgram $out/bin/$prog \
          --set UV_PYTHON_DOWNLOADS never \
          --prefix PATH : "${pkgs.lib.makeBinPath [unstable.python313]}" \
          --prefix LD_LIBRARY_PATH : "${pkgs.lib.makeLibraryPath [
        pkgs.stdenv.cc.cc.lib
        pkgs.zlib
      ]}"
      done
    '';
  };
in {
  home.packages = [
    uvForChroma
    claude.claude-code
    claude.herdr # terminal agent multiplexer
    codex.codex
    dev.opencode

    # Providers reuse the derivations above, so no second closure is pulled in. Cursor is off:
    # it would add a non-FHS code-cursor next to dev.code-cursor.fhs (./editors.nix).
    (claude.t3code.override {
      enableClaude = true;
      enableOpencode = true;
      codex = codex.codex;
      opencode = dev.opencode;
      gh = dev.gh;
      git = pkgs.git;
    })
  ];
}
