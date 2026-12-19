{
  inputs,
  pkgs,
  ...
}: {
  home.packages = with pkgs; [
    dunst
  ];

  home.file.".config/dunst" = {
    source = ./dunst;
    recursive = true;
  };
}
