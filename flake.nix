{
  description = "Sukashi - a NixOS desktop of dynamic islands";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    # Signs the boot images (sukashi.secureBoot.enable)
    lanzaboote.url = "github:nix-community/lanzaboote/v1.1.0";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager, lanzaboote }:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    desktop = part: import ./tests/desktop.nix { inherit pkgs part; sukashi = self.nixosModules.default; };
    greeter = scenario: import ./tests/greeter.nix { inherit pkgs scenario; };
  in {
    # The desktop. Options: modules/default.nix
    nixosModules.default = {
      imports = [
        home-manager.nixosModules.home-manager
        lanzaboote.nixosModules.lanzaboote
        (import ./modules/secure-boot.nix { inherit lanzaboote; })
        ./modules
      ];
    };

    # nix flake init -t github:joshua-heidrich/isola
    templates.default = {
      path = ./template;
      description = "A NixOS system with the Sukashi desktop";
    };

    # nix run .#demo: the desktop in a window, user and password "demo"
    nixosConfigurations.demo = nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [ self.nixosModules.default ./tests/demo.nix ];
    };
    apps.${system}.demo = {
      type = "app";
      program = "${self.nixosConfigurations.demo.config.system.build.vm}/bin/run-sukashi-vm";
    };

    checks.${system} = {
      desktop-islands = desktop "islands";
      desktop-looks = desktop "looks";
      desktop-sheets = desktop "sheets";
      # What the options turn into, without a VM
      options = import ./tests/options.nix { inherit nixpkgs pkgs; sukashi = self.nixosModules.default; };
      # The rules by which vulnerabilities count, without network or VM
      security-audit = pkgs.runCommand "security-audit-test" { } ''
        HOME=$TMPDIR ${pkgs.python3}/bin/python3 ${./tests/security-audit.py} ${./scripts} && touch $out
      '';
      udp-counter = import ./tests/udp-counter.nix { inherit pkgs; };
      milk-fades = pkgs.runCommand "milk-fades-test" { } ''
        export HOME=$TMPDIR LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe
        export LIBGL_DRIVERS_PATH=${pkgs.mesa}/lib/dri GBM_BACKENDS_PATH=${pkgs.mesa}/lib/gbm
        export __EGL_VENDOR_LIBRARY_FILENAMES=$(echo ${pkgs.mesa}/share/glvnd/egl_vendor.d/*mesa*.json)
        ${pkgs.python3.withPackages (p: [ p.numpy ])}/bin/python3 ${./tests/milk-fades.py} ${pkgs.libglvnd}/lib ${./liquid-glass/milk.frag} ${./liquid-glass/profile.frag} && touch $out
      '';
      greeter = greeter "login";
      greeter-fallback = greeter "fallback";
      greeter-gnome = greeter "gnome";
    };
  };
}
