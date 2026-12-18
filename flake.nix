{
  description = "NixOS for MacBook Pro Retina 15\" Early 2013 (MacBookPro10,1)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixos-hardware,
      home-manager,
      disko,
    }:
    let
      system = "x86_64-linux";
      user = {
        name = "asalikhov";
        fullName = "Ayaz Salikhov";
        email = "mathbunnyru@users.noreply.github.com";
      };
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    {
      # The laptop: `sudo nixos-rebuild switch --flake .#macbook`
      nixosConfigurations.macbook = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit user; };
        modules = [
          { nixpkgs.hostPlatform = system; }
          # apple-macbook-pro-10-1 minus its proprietary NVIDIA (Kepler, legacy 470) driver; nouveau works.
          nixos-hardware.nixosModules.apple-macbook-pro # mbpfan, Intel CPU/GPU, laptop
          nixos-hardware.nixosModules.common-pc-ssd
          disko.nixosModules.disko
          home-manager.nixosModules.home-manager
          ./hardware.nix
          ./disko.nix
          ./configuration.nix
          ./desktop.nix
          ./apps.nix
          ./keyboard.nix
        ];
      };

      # Installer ISO with the Broadcom Wi-Fi driver: `nix build .#iso`
      nixosConfigurations.installer = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit disko; };
        modules = [
          { nixpkgs.hostPlatform = system; }
          "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
          ./iso.nix
        ];
      };

      packages.${system}.iso = self.nixosConfigurations.installer.config.system.build.isoImage;

      checks.${system}.macbook = self.nixosConfigurations.macbook.config.system.build.toplevel;

      formatter = forAllSystems (s: nixpkgs.legacyPackages.${s}.nixfmt-tree);
    };
}
