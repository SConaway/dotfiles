{ pkgs, ... }:

{
  imports = [
    # Same base package set + nix settings the VMs get.
    ../../modules/shared.nix
  ];

  nixpkgs.hostPlatform = "x86_64-darwin";

  # Keep the upstream nix install; nix-darwin doesn't manage the daemon.
  nix.enable = false;

  # Move pre-existing dotfiles (e.g. ~/.zshrc) to *.backup instead of failing.
  home-manager.backupFileExtension = "backup";

  programs.zsh.enable = true;

  users.knownUsers = [ "steven" ];
  users.users.steven = {
    name = "steven";
    home = "/Users/steven";
    uid = 501;
  };
  system.primaryUser = "steven";

  # AeroSpace and Ghostty configs are linked by home-manager (users/steven).
  environment.systemPackages = [
    # 25.11 has 0.19.2, which can't parse the shared config (config-version 2).
    (pkgs.aerospace.overrideAttrs rec {
      version = "0.21.3-Beta";
      src = pkgs.fetchzip {
        url = "https://github.com/nikitabobko/AeroSpace/releases/download/v${version}/AeroSpace-v${version}.zip";
        hash = "sha256-JHXtF3IKUbge7z2cMBi4L9IruiByNPCIKugLe4ymvys=";
      };
    })
    pkgs.ghostty-bin
  ];
  fonts.packages = [ pkgs.nerd-fonts.meslo-lg ];
  system.defaults.dock.mru-spaces = false; # AeroSpace: don't auto-rearrange Spaces

  # No Homebrew: it no longer supports Intel Macs. Install Tailscale manually.

  environment.variables = {
    LANG = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
  };

  system.stateVersion = 6;
}
