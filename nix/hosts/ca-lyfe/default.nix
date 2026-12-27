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

  networking.hostName = "ca-lyfe";

  services.qemuGuest.enable = true;
  services.fstrim.enable = true;

  environment.systemPackages = with pkgs; [
    gh
  ];

  virtualisation.docker.enable = true;
  users.users.steven.extraGroups = [ "docker" ];

  services.tailscale.enable = true;
}
