{ ... }:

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

  # No Homebrew: it no longer supports Intel Macs. Install Tailscale manually.

  environment.variables = {
    LANG = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
  };

  system.stateVersion = 6;
}
