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
    ./disko.nix
    ../../modules/linux.nix
    ../../modules/attic-push-linux.nix
    inputs.agenix.nixosModules.default
  ];

  networking.hostName = "small";
  networking.networkmanager.enable = lib.mkForce false;

  networking.interfaces.enp3s0.useDHCP = lib.mkForce false;
  networking.interfaces.enp3s0.ipv4.addresses = [
    {
      address = "208.87.130.161";
      prefixLength = 24;
    }
  ];
  networking.defaultGateway = "208.87.130.1";
  networking.nameservers = [
    "1.1.1.1"
    "8.8.8.8"
  ];

  # BIOS boot — no EFI on this VPS
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = lib.mkForce false;
  boot.loader.grub.enable = true;

  services.qemuGuest.enable = true;
  services.fstrim.enable = true;

  # qxl's DRM/TTM console driver can deadlock (buffer eviction stuck on a
  # GPU fence that never signals, which blocks PID 1 itself via
  # drm_modeset_lock) leaving the guest fully unresponsive until a hard
  # power-cycle from the hypervisor. This host is headless VNC/serial-only,
  # so drop the accelerated console entirely rather than risk the hang.
  boot.blacklistedKernelModules = [ "qxl" ];

  services.tailscale.enable = true;

  # SSH is reachable over Tailscale only: this VPS has a public IP and was
  # taking constant brute-force traffic on port 22.
  services.openssh.openFirewall = false;
  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  environment.systemPackages = with pkgs; [
    leaf-markdown-viewer
  ];

  system.autoUpgrade.enable = lib.mkForce false;
  nix.gc.automatic = lib.mkForce false;
}
