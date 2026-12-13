{ config, pkgs, ... }:

{
  imports = [ ./shared.nix ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/Los_Angeles";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  programs.zsh.enable = true;

  # Run generic Linux binaries, such as the tools Mason installs for nvim.
  programs.nix-ld.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.steven = {
    isNormalUser = true;
    description = "steven";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    # Packages moved to shared.nix
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHa5ZkCZmgH2SA1S1BolZMm7172xb0AlOzkG1iYYJ32R"
    ];
    shell = pkgs.zsh;
  };

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = false;
  # NixOS defaults this to true, which still exposes PAM password prompts.
  services.openssh.settings.KbdInteractiveAuthentication = false;

  # Enable AppImage support
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # Allow passwordless sudo for wheel group (fixes deployment automation)
  security.sudo.wheelNeedsPassword = false;

  # Allow wheel users to manage nix (fixes 'untrusted user' warnings)
  nix.settings.trusted-users = [
    "root"
    "@wheel"
    "steven"
  ];

  # Updates are deployed with colmena; the channel-based autoUpgrade (no flake set) drifted from it.
  system.autoUpgrade.enable = false;

  # Nix Garbage Collection
  nix.gc = {
    automatic = true;
    options = "--delete-older-than 7d";
    dates = "daily";
  };

  documentation.nixos.enable = true;
  documentation.man.cache.enable = true;

  system.stateVersion = "25.05";
}
