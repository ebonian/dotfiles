{
  config,
  pkgs,
  inputs,
  ...
}: {
  imports = [
    ../../home/firefox.nix
    ../../home/clipboard-bridge.nix
    ../../home/dunst.nix
    ../../home/hyprland.nix
    ../../home/waybar.nix
    ../../home/zsh.nix
    ../../home/eww.nix
    ../../home/fastfetch.nix
    ../../home/ghostty.nix
    ../../home/tmux.nix
    ../../home/tofi.nix
    ../../home/vscodium.nix
    ../../home/zed.nix
  ];

  # Enable home manager
  programs.home-manager.enable = true;

  home.username = "poon";
  home.homeDirectory = "/home/poon";

  home.packages = with pkgs; let
    unstable = import inputs.nixpkgs-unstable {
      system = pkgs.system;
      config.allowUnfree = true;
    };
    dev = import inputs.nixpkgs-dev {
      system = pkgs.system;
      config.allowUnfree = true;
    };
    claude = import inputs.nixpkgs-claude {
      system = pkgs.system;
      config.allowUnfree = true;
    };
    brave = import inputs.nixpkgs-brave {
      system = pkgs.system;
      config.allowUnfree = true;
    };
    productivity = import inputs.nixpkgs-productivity {
      system = pkgs.system;
      config.allowUnfree = true;
    };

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
  in [
    # languages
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
    uvForChroma # uv + uvx, wrapped for NixOS (see the let binding above)

    # programs
    wofi
    neovim
    claude.claude-code
    dev.codex
    dev.opencode
    dev.code-cursor.fhs
    dev.antigravity-fhs
    dev.pencil
    dev.dbeaver-bin
    dev.arduino-ide
    dev.bruno
    dev.devtoolbox
    dev.bun
    dev.gh
    unstable.mongodb-compass
    unstable.trayscale
    unstable.cutecom
    unstable.lazyssh
    unstable.legcord
    telegram-desktop
    productivity.obsidian
    bitwarden-desktop
    google-cloud-sdk
    google-cloud-sql-proxy
    obs-studio
    xfce.thunar
    xfce.thunar-archive-plugin # Right-click archive/extract in Thunar
    xfce.ristretto
    xfce.tumbler
    xfce.mousepad
    xarchiver # Archive manager GUI
    zip
    unzip
    p7zip # 7z support
    unrar # RAR support
    galculator
    vlc
    libreoffice-qt6-fresh
    helvum
    realvnc-vnc-viewer
    remmina # RDP/VNC/SPICE remote desktop (FreeRDP-backed)
    moonlight-qt # Moonlight game/desktop streaming client (NVIDIA GameStream/Sunshine)
    firebase-tools
    prismlauncher
    unstable.jdk25

    # utilities
    overskride
    brightnessctl
    networkmanagerapplet
    libnotify
    grim
    slurp
    swappy
    eza
    yq
    jq
    ripgrep
    wlr-randr # Wayland replacement for xrandr
    nwg-displays # GUI for Wayland display management (like arandr)
    btop
    unstable.postgresql_18
    meow
    bat
    cloudflared
    ttyper
    ffmpeg
    nmap
    v4l-utils
    wl-clipboard
    dcfldd
  ];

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
          LocalForward 3003 localhost:3003
          LocalForward 8787 localhost:8787
          # Lets the remote's ~/bin/xclip shim read this machine's clipboard,
          # so Ctrl+V pastes images into Claude Code running over SSH.
          # Served by clipboard-bridge.service (../../home/clipboard-bridge.nix).
          RemoteForward 127.0.0.1:47777 127.0.0.1:47777
          ServerAliveInterval 30
          ServerAliveCountMax 3

        Host *
          ForwardAgent no
          AddKeysToAgent yes
          Compression no
          ServerAliveInterval 0
          ServerAliveCountMax 3
          HashKnownHosts no
          UserKnownHostsFile ~/.ssh/known_hosts
          ControlMaster no
          ControlPath ~/.ssh/master-%r@%n:%p
          ControlPersist no
      ''} \
      "$HOME/.ssh/config"
  '';

  # Remmina preferences
  # Seed remmina.pref ONCE with best-quality image scaling
  # (GDK_INTERP_HYPER = 3). This makes a "Scaled" RDP session — where the
  # remote keeps the host's own resolution and Remmina shrinks the picture
  # to fit our window — stay sharp instead of looking blurry/aliased.
  # Written only if absent: Remmina owns this file and rewrites it on exit,
  # so (unlike the SSH config above) we must NOT clobber it every rebuild.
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

  # Git configurations
  programs.git = {
    enable = true;
    userName = "ebonian";
    userEmail = "52095091+ebonian@users.noreply.github.com";
    extraConfig = {
      init.defaultBranch = "main";
      url = {
        "ssh://git@github.com" = {
          insteadOf = "https://github.com";
        };
      };
    };
    ignores = [
      ".direnv"
      ".envrc"
    ];
  };

  programs.chromium = {
    enable = true;
    package =
      (import inputs.nixpkgs-brave {
        system = pkgs.system;
        config.allowUnfree = true;
      }).brave;
    extensions = [
      {id = "nngceckbapebfimnlniiiahkandclblb";} # bitwarden
    ];
    commandLineArgs = [
      "--disable-features=WebRtcAllowInputVolumeAdjustment,EvictionThrottlesDraw"
      # "--ozone-platform=x11"
      # Use persistent profile directory to preserve sessions/cookies across updates
      "--user-data-dir=${config.home.homeDirectory}/.config/BraveSoftware/Brave-Browser"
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

  home.file.".local/share/jvm/jdk25".source = "${(import inputs.nixpkgs-unstable {
    system = pkgs.system;
    config.allowUnfree = true;
  }).jdk25}";

  home.activation.prismLauncherJavaDefault = config.lib.dag.entryAfter ["writeBoundary"] ''
    cfg="$HOME/.local/share/PrismLauncher/prismlauncher.cfg"
    java_path="$HOME/.local/share/jvm/jdk25/bin/java"
    if [ -f "$cfg" ] && [ -x "$java_path" ]; then
      run ${pkgs.gnused}/bin/sed -i \
        -e "s|^JavaPath=.*|JavaPath=$java_path|" \
        -e "s|^JavaVersion=.*|JavaVersion=25.0.2|" \
        -e "s|^JavaVendor=.*|JavaVendor=Oracle Corporation|" \
        -e "s|^JavaSignature=.*|JavaSignature=|" \
        -e "s|^AutomaticJavaSwitch=.*|AutomaticJavaSwitch=false|" \
        "$cfg"
    fi
    for inst in "$HOME/.local/share/PrismLauncher/instances"/*/instance.cfg; do
      [ -f "$inst" ] || continue
      if ${pkgs.gnugrep}/bin/grep -qE '^JavaVersion=1\.8\.' "$inst" 2>/dev/null; then
        run ${pkgs.gnused}/bin/sed -i \
          -e 's|^OverrideJavaLocation=.*|OverrideJavaLocation=false|' \
          -e '/^JavaPath=/d' \
          -e '/^JavaVersion=/d' \
          -e '/^JavaVendor=/d' \
          -e '/^JavaSignature=/d' \
          -e '/^JavaArchitecture=/d' \
          -e '/^JavaRealArchitecture=/d' \
          "$inst"
      fi
    done
  '';

  home.stateVersion = "25.05";
}
