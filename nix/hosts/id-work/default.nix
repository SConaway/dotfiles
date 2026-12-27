{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/linux.nix
    ../../modules/nvim.nix
    ../../modules/attic-push-linux.nix
    inputs.agenix.nixosModules.default
    ../../modules/agenix-pq.nix
  ];

  networking.hostName = "id-work";

  # Override time zone
  time.timeZone = lib.mkForce "America/Boise";

  networking.networkmanager.enable = lib.mkForce false;

  services.qemuGuest.enable = true;
  services.fstrim.enable = true;

  services.tailscale.enable = true;

  # Extra system packages
  environment.systemPackages =
    (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
      claude-code
    ])
    ++ [
      inputs.colmena.packages.${pkgs.stdenv.hostPlatform.system}.colmena
      pkgs.leaf-markdown-viewer
      pkgs.uv
    ];

  virtualisation.docker.enable = true;
  users.users.steven.extraGroups = [ "docker" ];
}
