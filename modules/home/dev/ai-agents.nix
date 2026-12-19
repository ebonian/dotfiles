# AI coding agents. claude-code, herdr and t3code come from the nixpkgs-claude
# pin and codex from nixpkgs-codex, so each can be bumped on its own.
{pkgs, ...}: let
  inherit (pkgs.pinned) unstable dev claude codex;

  # uv/uvx for claude-mem's chroma-mcp sidecar.
  #
  # Two NixOS problems are solved here, both scoped to this wrapper only:
  #
  # 1. `uvx --python 3.13` would otherwise download a python-build-standalone
  #    interpreter, which is a generic-linux binary and cannot run here (the
  #    stub /lib64/ld-linux-x86-64.so.2). UV_PYTHON_DOWNLOADS=never plus
  #    python313 on the wrapper's own PATH makes uv use the nix interpreter.
  #
  # 2. chroma-mcp pulls chromadb -> numpy/onnxruntime as manylinux wheels
  #    whose bundled .so files dlopen libstdc++.so.6 and libz.so.1. Those are
  #    not on any global loader path on NixOS, so numpy's C extension fails
  #    with "libstdc++.so.6: cannot open shared object file".
  #
  # LD_LIBRARY_PATH is set via wrapProgram, so it applies to uvx and the
  # python it spawns and NOTHING else. It is never exported into the shell,
  # so the system ssh keeps loading the system glibc and git push/pull over
  # SSH stays working. See the LD_LIBRARY_PATH rule in ~/.claude/CLAUDE.md --
  # this is the "pre-install / scope it, never re-leak it globally" case.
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
    uvForChroma # uv + uvx, wrapped for NixOS (see the let binding above)
    claude.claude-code
    claude.herdr # terminal agent multiplexer (herdr.dev)
    codex.codex
    dev.opencode

    # T3 Code -- web GUI that drives the agent CLIs already on this machine.
    #
    # The nixpkgs wrapper PATH-prefixes the enabled providers onto t3code's
    # OWN binaries via wrapProgram, so nothing is exported into the shell.
    #
    # Every provider is pointed at the exact derivation already installed
    # above, so enabling them costs nothing: no second claude-code, codex,
    # opencode, gh or git closure is pulled in. claude-code needs no override
    # because it already defaults to this pin. Cursor is left off -- it would
    # add a non-FHS code-cursor next to the dev.code-cursor.fhs in ./editors.nix; pass
    # `enableCursor = true; code-cursor = dev.code-cursor.fhs;` to wire it up.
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
