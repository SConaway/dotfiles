{
  description = "NixOS Hive";

  nixConfig = {
    extra-substituters = [ "https://colmena.cachix.org" ];
    extra-trusted-public-keys = [ "colmena.cachix.org-1:7BzpDnjjH8ki2CT3f6GdOk7QAzPOl+1t3LvTLXqYcSg=" ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    colmena = {
      url = "github:nix-community/colmena";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    darwin = {
      url = "github:lnl7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager-unstable = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # Intel Mac only: nixos-26.05 dropped x86_64-darwin, so 25.11 is the last
    # release that still builds for it. Kept separate from the inputs above.
    nixpkgs-intel.url = "github:NixOS/nixpkgs/nixos-25.11";
    darwin-intel = {
      url = "github:lnl7/nix-darwin/nix-darwin-25.11";
      inputs.nixpkgs.follows = "nixpkgs-intel";
    };
    home-manager-intel = {
      url = "github:nix-community/home-manager/release-25.11";
      inputs.nixpkgs.follows = "nixpkgs-intel";
    };
    determinate = {
      url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
      # this is only used on my mac.
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      colmena,
      darwin,
      home-manager,
      home-manager-unstable,
      agenix,
      disko,
      llm-agents,
      ...
    }@inputs:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      pkgs = forAllSystems (system: nixpkgs.legacyPackages.${system});

      mkHmConfig = hostname: {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = { inherit inputs hostname; };
        home-manager.users.steven = import ./users/steven/default.nix;
      };
    in
    {
      # macOS Configuration
      darwinConfigurations = {
        "mac" = darwin.lib.darwinSystem {
          system = "aarch64-darwin"; # Change to x86_64-darwin if on Intel Mac
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/mac/default.nix
            home-manager-unstable.darwinModules.home-manager
            (mkHmConfig "mac")
            inputs.determinate.darwinModules.default
          ];
        };

        # Old Intel Mac (x86_64-darwin), pinned to 25.11. Barebones: shared CLI
        # packages + the steven home-manager profile (zsh/atuin/git/nvim).
        #   darwin-rebuild switch --flake .#intel-mac
        "intel-mac" = inputs.darwin-intel.lib.darwinSystem {
          system = "x86_64-darwin";
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/intel-mac/default.nix
            inputs.home-manager-intel.darwinModules.home-manager
            (mkHmConfig "intel-mac")
          ];
        };
      };

      # NixOS Hive Configuration
      colmenaHive = colmena.lib.makeHive {
        meta = {
          nixpkgs = import nixpkgs {
            system = "x86_64-linux";
            # overlays = [ ];
          };
          nodeNixpkgs = {
            ca-actual = import nixpkgs-unstable {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            ca-media = import nixpkgs {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            ca-meshview = import nixpkgs {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            ca-qb = import nixpkgs {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            ca-work = import nixpkgs-unstable {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            ca-lyfe = import nixpkgs {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            nixpi = import nixpkgs {
              system = "aarch64-linux";
              # overlays = [ ];
            };
            id-attic = import nixpkgs {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            id-frigate = import nixpkgs {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            id-tailscale = import nixpkgs {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            id-work = import nixpkgs-unstable {
              system = "x86_64-linux";
              # overlays = [ ];
            };
            small = import nixpkgs-unstable {
              system = "x86_64-linux";
              # overlays = [ ];
            };
          };
          specialArgs = { inherit inputs; };

        };
        defaults = {
          deployment.buildOnTarget = true;
        };

        ca-media = {
          imports = [
            ./hosts/ca-media/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "ca-media")
          ];
          deployment.targetHost = "ca-media";
          deployment.targetUser = "steven";
          deployment.tags = [
            "ca"
            "linux"
          ];
        };

        ca-meshview = {
          imports = [
            ./hosts/ca-meshview/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "ca-meshview")
          ];
          deployment.targetHost = "ca-meshview";
          deployment.targetUser = "steven";
          deployment.tags = [
            "ca"
            "linux"
          ];
        };

        ca-qb = {
          imports = [
            ./hosts/ca-qb/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "ca-qb")
          ];
          deployment.targetHost = "ca-qb";
          deployment.targetUser = "steven";
          deployment.tags = [
            "ca"
            "linux"
          ];
        };

        ca-work = {
          imports = [
            ./hosts/ca-work/default.nix
            home-manager-unstable.nixosModules.home-manager
            (mkHmConfig "ca-work")
          ];
          deployment.targetHost = "ca-work";
          deployment.targetUser = "steven";
          deployment.allowLocalDeployment = true;
          deployment.tags = [
            "ca"
            "linux"
          ];
        };

        nixpi = {
          imports = [
            ./hosts/nixpi/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "nixpi")
          ];
          deployment.targetHost = "nixpi";
          deployment.targetUser = "steven";
          deployment.tags = [
            "pi"
            "linux"
          ];
        };

        ca-lyfe = {
          imports = [
            ./hosts/ca-lyfe/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "ca-lyfe")
          ];
          deployment.targetHost = "ca-lyfe";
          deployment.targetUser = "steven";
          deployment.tags = [
            "ca"
            "linux"
          ];
        };

        ca-actual = {
          imports = [
            ./hosts/ca-actual/default.nix
            home-manager-unstable.nixosModules.home-manager
            (mkHmConfig "ca-actual")
          ];
          deployment.targetHost = "ca-actual";
          deployment.targetUser = "steven";
          deployment.tags = [
            "ca"
            "linux"
          ];
        };

        id-attic = {
          imports = [
            ./hosts/id-attic/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "id-attic")
          ];
          deployment.targetHost = "id-attic";
          deployment.targetUser = "root";
          deployment.tags = [
            "id"
            "linux"
          ];
        };

        id-frigate = {
          imports = [
            ./hosts/id-frigate/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "id-frigate")
          ];
          deployment.targetHost = "id-frigate";
          deployment.targetUser = "steven";
          deployment.tags = [
            "id"
            "linux"
          ];
        };

        id-tailscale = {
          imports = [
            ./hosts/id-tailscale/default.nix
            home-manager.nixosModules.home-manager
            (mkHmConfig "id-tailscale")
          ];
          deployment.targetHost = "id-tailscale";
          deployment.targetUser = "steven";
          deployment.tags = [
            "id"
            "linux"
          ];
        };

        id-work = {
          imports = [
            ./hosts/id-work/default.nix
            home-manager-unstable.nixosModules.home-manager
            (mkHmConfig "id-work")
          ];
          deployment.targetHost = "id-work";
          deployment.targetUser = "steven";
          deployment.tags = [
            "id"
            "linux"
          ];
        };

        small = {
          imports = [
            ./hosts/small/default.nix
            home-manager-unstable.nixosModules.home-manager
            (mkHmConfig "small")
            disko.nixosModules.disko
          ];
          deployment.targetHost = "small";
          deployment.targetUser = "steven";
          deployment.tags = [
            "linux"
          ];
        };
      };

      # enable `sudo nixos-install --flake  .#<host>`
      nixosConfigurations = self.colmenaHive.nodes;

      # `nix fmt` from the repo root: nixfmt for .nix, stylua for nvim's lua
      # (uses nvim/.stylua.toml).
      formatter = forAllSystems (
        system:
        let
          p = pkgs.${system};
        in
        p.nixfmt-tree.override {
          runtimeInputs = [
            p.nixfmt
            p.stylua
          ];
          settings = {
            on-unmatched = "info";
            tree-root-file = ".git/index";
            formatter.nixfmt = {
              command = "nixfmt";
              includes = [ "*.nix" ];
            };
            formatter.stylua = {
              command = "stylua";
              options = [
                "--config-path"
                "nvim/.stylua.toml"
              ];
              includes = [ "*.lua" ];
            };
          };
        }
      );

      devShells = forAllSystems (system: {
        default = pkgs.${system}.mkShell {
          buildInputs = [
            pkgs.${system}.colmena
            agenix.packages.${system}.default
          ];
        };
      });
    };
}
