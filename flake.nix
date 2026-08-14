{
  description = "Nixos Flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-dev.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-claude.url = "github:nixos/nixpkgs/2f388e38b124530c4eac5e1766885c8391d84d82";
    nixpkgs-brave.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-productivity.url = "github:nixos/nixpkgs/nixos-unstable";
    # Pinned to the commit carrying vscodium 1.126.04524 / zed-editor 1.14.2.
    # Kept separate from nixpkgs-dev so bumping the editors doesn't drag the
    # whole dev toolchain (codex, opencode, cursor, bun, gh, ...) along.
    nixpkgs-editors.url = "github:nixos/nixpkgs/0e251e24a4f24e036a084b6b4b2d2491af4167f4";

    hyprland.url = "github:hyprwm/Hyprland";
    hyprpaper.url = "github:hyprwm/hyprpaper";

    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    nixpkgs-unstable,
    nixpkgs-dev,
    nixpkgs-claude,
    nixpkgs-brave,
    nixpkgs-productivity,
    nixpkgs-editors,
    home-manager,
    hyprland,
    hyprpaper,
    ...
  } @ inputs: {
    nixosConfigurations = {
      poon-nixos = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit nixpkgs-unstable home-manager;};
        modules = [
          ./nixos/hosts/poon-nixos

          hyprland.nixosModules.default

          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";

            home-manager.users.poon = import ./nixos/hosts/poon-nixos/home.nix;

            home-manager.extraSpecialArgs = {inherit inputs;};
          }
        ];
      };
    };
  };
}
