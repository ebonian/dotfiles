{pkgs, ...}: let
  inherit (pkgs.pinned) editors;

  # Remote-SSH for VSCodium.
  #
  # VSCodium cannot use Microsoft's ms-vscode-remote.remote-ssh: it is published
  # only to MS's own marketplace (VSCodium ships Open VSX) and its licence
  # restricts it to official VS Code builds. jeanp413.open-remote-ssh is the
  # Open VSX equivalent and registers the same `ssh-remote` authority resolver,
  # so the "Open Remote Window" (><) button works.
  #
  # Built from the Open VSX .vsix by hand because nixpkgs has no
  # vscode-extensions.jeanp413.open-remote-ssh, and vscode-utils'
  # buildVscodeMarketplaceExtension hardcodes the MS marketplace URL.
  #
  # On connect it downloads a matching vscodium-reh-linux-x64-<version>.tar.gz
  # onto the remote host, so this only works while VSCodium's version (pinned via
  # nixpkgs-editors in flake.nix) has a published REH build.
  open-remote-ssh = editors.vscode-utils.buildVscodeExtension rec {
    pname = "open-remote-ssh";
    version = "0.3.1";

    vscodeExtPublisher = "jeanp413";
    vscodeExtName = "open-remote-ssh";
    vscodeExtUniqueId = "${vscodeExtPublisher}.${vscodeExtName}";

    src = pkgs.fetchurl {
      url = "https://open-vsx.org/api/${vscodeExtPublisher}/${vscodeExtName}/${version}/file/${vscodeExtUniqueId}-${version}.vsix";
      name = "${vscodeExtPublisher}-${vscodeExtName}-${version}.vsix";
      hash = "sha256-xvFrIlq4aSXyvZ6Mxbox5hSXjM+hIPFQm99umeW+8T8=";
    };

    meta = {
      description = "Remote development over SSH for VSCodium";
      homepage = "https://github.com/jeanp413/open-remote-ssh";
      license = pkgs.lib.licenses.mit;
      platforms = pkgs.lib.platforms.all;
    };
  };
in {
  programs.vscode = {
    enable = true;
    package = editors.vscodium-fhs;

    # Keep the extensions directory managed manually (mutable) so extensions
    # installed via the GUI — and auto-updaters like claude-code/supermaven —
    # keep working untouched.
    #
    # With mutableExtensionsDir = true and only the default profile in use,
    # home-manager symlinks each *declared* extension in individually rather
    # than replacing the whole directory, so the list below and the GUI-managed
    # extensions coexist. Only declare things that must survive a fresh install.
    mutableExtensionsDir = true;

    profiles.default.extensions = [open-remote-ssh];

    # Declarative settings.json. Dotted keys are quoted so they stay flat JSON
    # keys rather than being expanded into nested objects.
    profiles.default.userSettings = {
      "extensions.experimental.affinity" = {
        "asvetliakov.vscode-neovim" = 1;
      };
      "editor.fontSize" = 20;
      "workbench.sideBar.location" = "right";
      "workbench.iconTheme" = "material-icon-theme";
      "editor.fontFamily" = "CaskaydiaCove Nerd Font";
      "[jsonc]" = {
        "editor.defaultFormatter" = "vscode.json-language-features";
      };
      "editor.fontLigatures" = true;
      "[css]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
      };
      "editor.formatOnSave" = true;
      "[scss]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
      };
      "window.menuBarVisibility" = "toggle";
      "window.titleBarStyle" = "native";
      "[typescript]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
      };
      "editor.lineNumbers" = "relative";
      "[typescriptreact]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
      };
      "[javascript]" = {
        "editor.defaultFormatter" = "esbenp.prettier-vscode";
      };
      "workbench.colorTheme" = "AMOLED";
      "svelte.enable-ts-plugin" = true;
      # Skips open-remote-ssh's platform-detection round trip on connect.
      # Keys are ~/.ssh/config host aliases (see home.activation.sshConfig in users/poon/home.nix).
      "remote.SSH.remotePlatform" = {
        "poon-wsl" = "linux";
        "poon-pc-wsl" = "linux";
      };
      # Extensions open-remote-ssh installs on every SSH host at connect time
      # (they become `--install-extension <id>` flags on the remote REH server's
      # boot command). Needed for workspace-kind extensions, which are disabled
      # in a remote window unless present remote-side — a local install of them
      # is inert. The remote host needs no VSCodium of its own; the REH server
      # is downloaded there automatically.
      "remote.SSH.defaultExtensions" = ["AINX.hylo-html-preview"];
      "editor.minimap.enabled" = false;
      "workbench.activityBar.location" = "top";
      "workbench.layoutControl.enabled" = false;
      "[json]" = {
        "editor.defaultFormatter" = "vscode.json-language-features";
      };
      "camouflage.enabled" = false;
      "python.languageServer" = "Default";
      "claudeCode.preferredLocation" = "panel";
      "claudeCode.selectedModel" = "default";
      "window.commandCenter" = false;
      "window.customTitleBarVisibility" = "never";
    };
  };
}
