{
  description = "NixOS Hive";

  nixConfig = {
    extra-substituters = [
      "https://colmena.cachix.org"
      "https://nixos-raspberrypi.cachix.org"
    ];
    extra-trusted-public-keys = [
      "colmena.cachix.org-1:7BzpDnjjH8ki2CT3f6GdOk7QAzPOl+1t3LvTLXqYcSg="
      "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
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
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager-unstable = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # 26.05 leftovers. It's the last release supporting x86_64-darwin, so the
    # Intel Mac stays on it, using the branch that is tested and cached for macOS.
    nixpkgs-intel.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    darwin-intel = {
      url = "github:lnl7/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs-intel";
    };
    # Also used by nixpi5: nixos-raspberrypi's nixpkgs is still on 26.05.
    home-manager-2605 = {
      url = "github:nix-community/home-manager/release-26.05";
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
    # Deliberately no `inputs.nixpkgs.follows`: the prebuilt kernel/packages in
    # the cachix cache only match nixos-raspberrypi's own pinned nixpkgs.
    nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/main";
    # No nixpkgs follows: it tracks unstable closely and breaks when ours lags
    # (e.g. a missing rust_1_100), so let it use its own pin.
    llm-agents.url = "github:numtide/llm-agents.nix";
    # Boot progress screen (nixpi5). Source only: its NixOS module builds it
    # with the host's own nixpkgs, so none of its flake inputs come along.
    bootvine = {
      url = "git+https://codeberg.org/wvhulle/bootvine";
      flake = false;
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
      home-manager-2605,
      nixpkgs-intel,
      agenix,
      disko,
      llm-agents,
      nixos-raspberrypi,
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
      pkgs = forAllSystems (
        system: (if system == "x86_64-darwin" then nixpkgs-intel else nixpkgs).legacyPackages.${system}
      );

      sshKeys = [
        "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAxX0uqO5Oec1ibVrS89ZfkD4xWP9mLaPkcSTUyhtNDoOOf0p9HaR8Dhu6/SiO+LCfvnMn/8FfAEOkjfkxQYstDsGi6qXVarE4sX7R+Z0p0RbvCdmBNaQwdEtHhNFCpV7wT1lK9pWm5SufuLiCE3zGdgHhpjvIAX8wD3TDU6KT8Dtc2HBBNR2BzrCRsWgGvFD3YAj2agQKnR3cpZdtPsionCn57gVXQ1arj2DV+3ocr5jK1NcnTunoeb+DWMT6sB/QN2AdsAI76sefiAEjf0Ww7jpyM0MFE81QZtM3ZFxYlrsftwBA8rtgurqSZD8e/8An6LvxctPouEz3o8JY6YCVNRAXZAh6ibk4OmpWr61ce6PN4kRDYwH7VjVadiGU9VhlBGEpncEOHc6vumMo7ZUqzX2o+QJ+oaLPwp7cHVjHGKIrbcQq2kW7Gnv7mphqYnKCwPGsVN+MX/cYND/kQ2GBXIk4YhoD7lIWGKLefPmrbMdLzyIWmXwPr7oFthc/6Rpr2FlgntVHLLiL8UkUTE0me9d8UbYhl6sHFTgj2xu5nM4HOUbAx9/sniLJtk7TbKH96v0kCHtoYG5fmZD7FEJUJN/ECzEmYEqQV1V72m18o2z47OPJfNxZ61Obwk/j8jwxUAUZwSA1dAaVcWYPR1D2JbxdKfptTCpy1kyCw9PCSnkgpW1WVW/4BEsOWVZribDXKz8CYLfltQvSLbDizFeyjOYJEZ4TQyX/3iT+jnnOCFcHG/etoRzfAX7spuGQReG82d2ezVBuUHHboO/8gKq/W83rYcXu3WXfe89Lx7soQEbLdDPifax+4WdNCAFeLH/wJ3eHzeEORKCpYkVGHj5Bamb/9NW17s0HKV851o59qqGIwbrveEq8wG3yrAt1aTI8idbAwdvEVLAPGWivEdb8LAlxt6B4KAL/NWCruwe4j34mkgOvLcwrDzjEx6t4MpjsrwvNn4Z2wzsdb+ZJoBabcYP3TYzeVo1kM5//PxdX8OX1paOnz4PuCNROsEOk90FY4M4ROEO3CFDJGxgzjY4o2d1j5EhFz3vAH2dsGvHq4fAbAxTX49pHpUWVe2qwpVhsjuA8rV/0PfjIE5An4+zcEmei1Zghlo+EzydL68f/dWuWjtwauO8ucDi3PcWusRvD3hz6cTyNMZIaaZApgN1G/IMvIO1eIOHC96mXHV1f2XoBan9jUG0LXr6zSk84F8o9By/nxhB8E/RHAEloviFRTEt3yyRcCjdWolfNYZqS7/ra10+ZECzEpd0iP2JDRMRyM/GFvDiJxOcUULQQIoYPh1MGPcH/gCPb84VKvZt6zu3Kn3M9CWu03SRti7VaPCMrZZxI8aQY3+DAlFRgz/SD846pKXwG1xREJHydAYQB1d4YsQWJ2e+UM9HokxTRuwUy9wMTTO/Kec3bR2USD9CogopvZMtp8I/Rqev03U7JGT2gza2NXVNY49XQcU67qVB0QSKSbzbZsGG9cHumOcYrHUvz2bPhw09byqJYYI7j2MILLT2jX3sE7d3PPbGuDqzBn91JnrGMYU/imsBKj3UF21RZgMcqB6MEqi8UwPgA5a2nZl3a+bfm0ftBkJR/lXg3zSDlbeieY95hEIwf5SgCSgTpPp0hO9fgVhxlRIE9Jb8r3xlUBwpCboew+ytFL9s8hH79nexJgGTkbTBxPowqT5n60K3YBBV+5OUnEu3V9Q3efZvIo5WxNt0JbBYg8k/f0LmmnXVk9YuQU1D/LdRvcrZEC5LJ0dy6fXmBhAujG+oeyz8QXuArF1jZGrhu9jlY"
      ];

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

        # Old Intel Mac (x86_64-darwin), pinned to 26.05. Barebones: shared CLI
        # packages + the steven home-manager profile (zsh/atuin/git/nvim).
        #   darwin-rebuild switch --flake .#intel-mac
        "intel-mac" = inputs.darwin-intel.lib.darwinSystem {
          system = "x86_64-darwin";
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/intel-mac/default.nix
            home-manager-2605.darwinModules.home-manager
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
            # nixos-raspberrypi's own nixpkgs, so the cachix kernel/firmware hit.
            nixpi5 = import nixos-raspberrypi.inputs.nixpkgs {
              system = "aarch64-linux";
            };
            ca-lyfe = import nixpkgs {
              system = "x86_64-linux";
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
          # nixos-raspberrypi's board modules look this up as a module arg.
          nodeSpecialArgs.nixpi5 = { inherit nixos-raspberrypi; };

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

        # Same wiring as nixos-raspberrypi.lib.nixosSystem (see its
        # lib/internal.nix); `nixos-raspberrypi` reaches modules via specialArgs.
        nixpi5 = {
          imports = [
            nixos-raspberrypi.lib.int.default-nixos-raspberrypi-config
            nixos-raspberrypi.nixosModules.trusted-nix-caches
            nixos-raspberrypi.nixosModules.raspberry-pi-5.base
            nixos-raspberrypi.nixosModules.raspberry-pi-5.display-vc4
            nixos-raspberrypi.nixosModules.raspberry-pi-5.bluetooth
            ./hosts/nixpi5/default.nix
            home-manager-2605.nixosModules.home-manager
            (mkHmConfig "nixpi5")
          ];
          deployment.targetHost = "nixpi5";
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
      nixosConfigurations = self.colmenaHive.nodes // {
        # Headless installer image with my SSH key and wifi baked in:
        #   WIFI_PSK='...' nix build --impure .#installerImages.nixpi5
        # (--impure so the passphrase is read from the environment, not git.)
        nixpi5-installer = nixos-raspberrypi.lib.nixosInstaller {
          specialArgs = inputs // {
            inherit nixos-raspberrypi;
          };
          modules = [
            nixos-raspberrypi.inputs.nixos-images.nixosModules.sdimage-installer
            (
              {
                config,
                lib,
                modulesPath,
                ...
              }:
              {
                imports = with nixos-raspberrypi.nixosModules; [
                  raspberry-pi-5.base
                ];
                disabledModules = [
                  (modulesPath + "/installer/sd-card/sd-image-aarch64-installer.nix")
                ];
                image.baseName =
                  let
                    cfg = config.boot.loader.raspberry-pi;
                  in
                  lib.mkOverride 40 "nixos-installer-rpi${cfg.variant}-${cfg.bootloader}";

                # Wifi for headless first boot. Same SSID as hosts/nixpi5.
                networking.networkmanager.enable = lib.mkForce false;
                networking.wireless.iwd.enable = lib.mkForce false;
                networking.wireless = {
                  enable = lib.mkForce true;
                  interfaces = [ "wld0" ];
                  networks."MyFi".psk = builtins.getEnv "WIFI_PSK";
                };
                hardware.enableRedistributableFirmware = true;

                users.users.nixos.openssh.authorizedKeys.keys = sshKeys;
                users.users.root.openssh.authorizedKeys.keys = sshKeys;
              }
            )
          ];
        };
      };

      installerImages.nixpi5 = self.nixosConfigurations.nixpi5-installer.config.system.build.sdImage;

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
            # Not agenix.packages: that's built from 26.11, which has no x86_64-darwin.
            (pkgs.${system}.callPackage "${agenix}/pkgs/agenix.nix" { })
          ];
        };
      });
    };
}
