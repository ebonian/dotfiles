# Builds one NixOS machine; hosts opt into module groups in hosts/<hostname>/{default,home}.nix.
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
