{
  pkgs,
  config,
  ...
}: {
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    syntaxHighlighting.enable = true;
    shellAliases = {
      ls = "exa --icons";
      ll = "exa --icons -l";
      la = "exa --icons -la";
      tree = "exa --icons -T";
      minecraft = "nohup prismlauncher >/dev/null 2>&1 &";
    };
    history = {
      size = 10000;
      path = "${config.xdg.dataHome}/zsh/history";
    };
    autosuggestion.enable = true;
    # Terminals start with a 1024 soft fd limit (hard is 524288). `ssh
    # poon-pc-wsl` binds 1000 LocalForwards on both 127.0.0.1 and ::1 --
    # ~2000 sockets -- so at 1024 it fails with "cannot listen to port" and
    # "dup() in/out/err failed". Raising the soft limit needs no privilege.
    initContent = ''
      ulimit -Sn 65536 2>/dev/null
    '';
    oh-my-zsh = {
      enable = true;
      plugins = ["git"];
      theme = "robbyrussell";
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
