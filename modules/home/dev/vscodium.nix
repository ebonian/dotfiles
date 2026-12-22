{pkgs, ...}: let
  inherit (pkgs.pinned) editors;

  # Remote-SSH for VSCodium: Microsoft's remote-ssh is MS-marketplace/VS Code-only, and nixpkgs
  # lacks open-remote-ssh, so it's built from the Open VSX .vsix. Needs a published REH build
  # for the pinned VSCodium version.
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

    # Mutable so GUI-installed and self-updating extensions keep working; declared ones are
    # symlinked in alongside them.
    mutableExtensionsDir = true;

    profiles.default.extensions = [open-remote-ssh];

    # Dotted keys are quoted so they stay flat JSON keys.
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
      # Skips platform detection on connect; keys are ~/.ssh/config host aliases.
      "remote.SSH.remotePlatform" = {
        "poon-wsl" = "linux";
        "poon-pc-wsl" = "linux";
      };
      # Installed on each SSH host at connect; workspace extensions only run remote-side.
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
