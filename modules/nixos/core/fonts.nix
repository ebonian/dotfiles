{
  pkgs,
  lib,
  ...
}: {
  fonts = {
    packages = with pkgs; [
      # for VNC Viewer
      xorg.fontadobe100dpi
      xorg.fontadobe75dpi
      xorg.fontbh100dpi
      xorg.fontbh75dpi
      xorg.fontmiscmisc

      dejavu_fonts

      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-emoji
      fira-code
      fira
      ibm-plex
      jetbrains-mono
      fira-code-symbols
      powerline-fonts
      pkgs.nerd-fonts.caskaydia-cove
    ];

    fontconfig = {
      defaultFonts = {
        serif = ["Noto Sans Thai"];
        sansSerif = ["Noto Sans Thai"];
        monospace = ["CaskaydiaCove Nerd Font"];
      };

      # Without lang="th", Chromium falls back per character and FreeSerif wins
      # for Thai. fontconfig can only test "charset contains", so add one strong
      # rule per Thai codepoint (U+0E01..U+0E5B).
      # Verify: fc-match ':charset=0e25:lang=en' family  -> Noto Sans Thai
      localConf = let
        rule = cp: ''
          <match target="pattern">
            <test name="charset" compare="contains"><charset><int>${toString cp}</int></charset></test>
            <edit name="family" mode="prepend" binding="strong"><string>Noto Sans Thai</string></edit>
          </match>
        '';
      in ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
        ${lib.concatMapStrings rule (lib.range 3585 3675)}
        </fontconfig>
      '';
    };

    fontDir.enable = true;
  };
}
