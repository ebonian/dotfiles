# Builds one NixOS machine.
#
# Every host gets: the pinned-package overlay, modules/nixos/core, the user's
# account (users/<user>/nixos.nix), Hyprland's NixOS module and home-manager
# with modules/home/core + users/<user>/home.nix.
#
# Everything else is opt-in: hosts/<hostname>/default.nix imports the NixOS
# groups it wants (desktop, dev, hardware/*), and hosts/<hostname>/home.nix,
# if present, imports the home-manager groups (desktop, browsers, dev, apps).
#
# `user` and `hostname` are passed to every NixOS and home-manager module as
# module arguments.
{inputs}: {
  hostname,
  system ? "x86_64-linux",
  user ? "poon",
}: let
  hostHome = ../hosts + "/${hostname}/home.nix";
in
  inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    specialArgs = {inherit inputs user hostname;};
    modules = [
      ../hosts/${hostname}
      ../modules/nixos/core
      ../users/${user}/nixos.nix
      {nixpkgs.overlays = [(import ../overlays {inherit inputs;})];}

      inputs.hyprland.nixosModules.default

      inputs.home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "backup";
        home-manager.extraSpecialArgs = {inherit inputs user hostname;};
        home-manager.users.${user}.imports =
          [
            ../users/${user}/home.nix
            ../modules/home/core
          ]
          ++ inputs.nixpkgs.lib.optional (builtins.pathExists hostHome) hostHome;
      }
    ];
  }
