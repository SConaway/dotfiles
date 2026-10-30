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
  ];

  networking.hostName = "ca-work";

  services.qemuGuest.enable = true;
  services.fstrim.enable = true;

  services.tailscale.enable = true;

  # Desktop
  # services.xserver.enable = true;
  # services.xserver.displayManager.lightdm.enable = true;
  # services.desktopManager.budgie.enable = true;

  # Extra user packages
  # users.users.steven.packages = with pkgs; [
  # ];

  # Extra system packages
  environment.systemPackages =
    (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
      claude-code
    ])
    ++ [
      inputs.colmena.packages.${pkgs.stdenv.hostPlatform.system}.colmena
      pkgs.leaf-markdown-viewer
    ];

  # programs.nix-ld.enable = true;
  # programs.nix-ld.libraries = with pkgs; [
  #   stdenv.cc.cc.lib
  # ];

  networking.firewall.allowedTCPPorts = [ 8000 ];

  # Disabled in original
  system.autoUpgrade.enable = lib.mkForce false;
  nix.gc.automatic = lib.mkForce false;

  virtualisation.docker = {
    enable = true;
  };
  users.users.steven.extraGroups = [ "docker" ];
}
