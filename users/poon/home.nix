# poon's identity and per-user settings, the same on every machine. Which
# program groups a machine gets is chosen in hosts/<host>/home.nix.
{
  config,
  pkgs,
  ...
}: {
  # Enable home manager
  programs.home-manager.enable = true;

  home.username = "poon";
  home.homeDirectory = "/home/poon";

  # SSH configurations
  # ~/.ssh/config is written as a mutable regular file by the activation
  # script below (single owner). Do NOT re-enable programs.ssh: it makes
  # home-manager fight over the same file and breaks every rebuild with
  # "Existing file ... would be clobbered by backing up" (AddKeysToAgent
  # is already set in the file content).
  home.activation.sshConfig = config.lib.dag.entryAfter ["writeBoundary"] ''
    run ${pkgs.coreutils}/bin/install -m 0600 -D \
      ${pkgs.writeText "ssh-config" ''
      Host poon-wsl poon-pc-wsl
        HostName poon-pc-wsl
        User poon
        LocalForward 4938 localhost:4938
        LocalForward 8787 localhost:8787
        # Remote 3000-3999 land on 30000-30999 here (remote port + 27000),
        # so a local dev server can keep using 3000-3999 on this machine
        # without colliding. ssh has no range syntax, so the 1000 lines are
        # generated.
        ${pkgs.lib.concatMapStringsSep "\n  " (p: "LocalForward ${toString (p + 27000)} localhost:${toString p}") (pkgs.lib.range 3000 3999)}
        # Lets the remote's ~/bin/xclip shim read this machine's clipboard,
        # so Ctrl+V pastes images into Claude Code running over SSH.
        # Served by clipboard-bridge.service (modules/home/desktop/clipboard-bridge.nix).
        RemoteForward 127.0.0.1:47777 127.0.0.1:47777
        ServerAliveInterval 30
        ServerAliveCountMax 3
        # No multiplexing for this host. With ControlPersist the first ssh
        # forks the master into the background, but the LocalForward
        # listeners stay in the foreground mux client, which never
        # accept()s -- every forwarded port silently hangs.
        ControlMaster no
        ControlPath none

      Host *
        ForwardAgent no
        AddKeysToAgent yes
        Compression yes
        ServerAliveInterval 0
        ServerAliveCountMax 3
        HashKnownHosts no
        UserKnownHostsFile ~/.ssh/known_hosts
        ControlMaster auto
        ControlPath ~/.ssh/master-%C
        ControlPersist 10m
    ''} \
      "$HOME/.ssh/config"
  '';

  # Git configurations
  programs.git = {
    enable = true;
    userName = "ebonian";
    userEmail = "52095091+ebonian@users.noreply.github.com";
    extraConfig = {
      init.defaultBranch = "main";
      # Only pushes go over SSH. A blanket insteadOf also sent every background
      # HTTPS fetch (e.g. Claude Code's plugin checks) through SSH, so gpg-agent
      # kept popping up a passphrase prompt for the key.
      url = {
        "ssh://git@github.com" = {
          pushInsteadOf = "https://github.com";
        };
      };
      # HTTPS fetches of private repos log in with gh's token (as `gh auth
      # setup-git` would), no prompt.
      credential."https://github.com".helper = "!${pkgs.gh}/bin/gh auth git-credential";
    };
    ignores = [
      ".direnv"
      ".envrc"
    ];
  };

  # Setup editor variable
  programs.bash.sessionVariables = {
    EDITOR = "nvim";
  };
  home.sessionVariables = {
    EDITOR = "nvim";
    # Ensure tofi and other launchers can find desktop entries from home-manager
    XDG_DATA_DIRS = "$HOME/.nix-profile/share:$XDG_DATA_DIRS";
  };

  home.file.".gnupg/gpg-agent.conf".text = ''
    default-cache-ttl-ssh 34560000
    max-cache-ttl-ssh 34560000
  '';

  home.stateVersion = "25.05";
}
