{
  description = "My Sukashi system";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    sukashi.url = "github:joshua-heidrich/isola";
    sukashi.inputs.nixpkgs.follows = "nixpkgs";
    sukashi.inputs.home-manager.follows = "home-manager";
  };

  outputs = { nixpkgs, sukashi, ... }: {
    # The name has to be the host name (networking.hostName)
    nixosConfigurations.sukashi = nixpkgs.lib.nixosSystem {
      modules = [
        sukashi.nixosModules.default
        ./hardware-configuration.nix
        ./configuration.nix
      ];
    };
  };
}
