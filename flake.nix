{
  description = "Noonix - NixOS Hyprland system with Catppuccin everything";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-apps.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin.url = "github:catppuccin/nix";
  };

  outputs = {
    nixpkgs,
    home-manager,
    catppuccin,
    nixos-hardware,
    ...
  } @ inputs: let
    mkSystem = {
      hostModule,
      hardwareModule,
    }:
      nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};

        modules = [
          hostModule
          hardwareModule

          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager

          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;

            home-manager.users.nielsing.imports = [
              ./home-manager/home.nix
              catppuccin.homeModules.catppuccin
            ];

            home-manager.extraSpecialArgs = {inherit inputs;};
          }
        ];
      };
  in {
    packages.x86_64-linux.doh = nixpkgs.legacyPackages.x86_64-linux.callPackage ./packages/doh {};

    nixosConfigurations = {
      loonix = mkSystem {
        hostModule = ./hosts/noonix;
        hardwareModule = nixos-hardware.nixosModules.lenovo-thinkpad-t14s;
      };

      ctfnix = mkSystem {
        hostModule = ./hosts/ctf;
        hardwareModule = nixos-hardware.nixosModules.lenovo-thinkpad-t480s;
      };
    };
  };
}
