{
  description = "My Isola system";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    isola.url = "github:joshua-heidrich/isola";
    isola.inputs.nixpkgs.follows = "nixpkgs";
    isola.inputs.home-manager.follows = "home-manager";
  };

  outputs = { nixpkgs, isola, ... }: {
    # The name has to be the host name (networking.hostName)
    nixosConfigurations.isola = nixpkgs.lib.nixosSystem {
      modules = [
        isola.nixosModules.default
        ./hardware-configuration.nix
        ./configuration.nix
      ];
    };
  };
}
