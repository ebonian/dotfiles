# Per-user settings shared by every machine; program groups are chosen in hosts/<host>/home.nix.
{
  config,
  pkgs,
  ...
}: {
  programs.home-manager.enable = true;

  home.username = "poon";
  home.homeDirectory = "/home/poon";

  # Written by activation as a mutable file. Don't re-enable programs.ssh: it fights over the
  # same file and breaks rebuilds ("would be clobbered").
  home.activation.sshConfig = config.lib.dag.entryAfter ["writeBoundary"] ''
    run ${pkgs.coreutils}/bin/install -m 0600 -D \
      ${pkgs.writeText "ssh-config" ''
      Host poon-wsl poon-pc-wsl
        HostName poon-pc-wsl
        User poon
        LocalForward 4938 localhost:4938
        LocalForward 8787 localhost:8787
        # Remote 3000-3999 -> local 30000-30999, so local dev servers don't collide.
        ${pkgs.lib.concatMapStringsSep "\n  " (p: "LocalForward ${toString (p + 27000)} localhost:${toString p}") (pkgs.lib.range 3000 3999)}
        # Lets the remote's xclip shim read this clipboard (clipboard-bridge.service).
        RemoteForward 127.0.0.1:47777 127.0.0.1:47777
        ServerAliveInterval 30
        ServerAliveCountMax 3
        # No multiplexing: LocalForwards in a ControlPersist mux client never accept(), so ports hang.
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

  programs.git = {
    enable = true;
    userName = "ebonian";
    userEmail = "52095091+ebonian@users.noreply.github.com";
    extraConfig = {
      init.defaultBranch = "main";
      # Only pushes over SSH; SSH fetches made gpg-agent prompt for the key passphrase.
      url = {
        "ssh://git@github.com" = {
          pushInsteadOf = "https://github.com";
        };
      };
      # HTTPS fetches authenticate with gh's token.
      credential."https://github.com".helper = "!${pkgs.gh}/bin/gh auth git-credential";
    };
    ignores = [
      ".direnv"
      ".envrc"
    ];
  };

  programs.bash.sessionVariables = {
    EDITOR = "nvim";
  };
  home.sessionVariables = {
    EDITOR = "nvim";
    # So launchers (tofi) find home-manager desktop entries.
    XDG_DATA_DIRS = "$HOME/.nix-profile/share:$XDG_DATA_DIRS";
  };

  home.file.".gnupg/gpg-agent.conf".text = ''
    default-cache-ttl-ssh 34560000
    max-cache-ttl-ssh 34560000
  '';

  home.stateVersion = "25.05";
}
