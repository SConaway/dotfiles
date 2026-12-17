{
  pkgs,
  lib,
  hostname,
  ...
}:

let
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  homeDir = if isDarwin then "/Users/steven" else "/home/steven";
in
{
  imports = [
    ./nvim.nix
    ./zsh.nix
  ];

  home.username = "steven";
  home.homeDirectory = homeDir;

  home.stateVersion = "24.05";

  programs.home-manager.enable = true;

  # Link other config files
  home.file = {
    ".gitconfig".source = ../../modules/files/config/git/gitconfig;
    ".gitignore_global".source = ../../modules/files/config/git/gitignore_global;
    ".gitconfig.os".source =
      if isDarwin then
        ../../modules/files/config/git/gitconfig-darwin
      else
        ../../modules/files/config/git/gitconfig-linux;
  };

  xdg.configFile =
    lib.optionalAttrs (isDarwin || hostname == "nixpi5") {
      "alacritty/alacritty.toml".source = ../../modules/files/config/alacritty/alacritty.toml;
    }
    // lib.optionalAttrs isDarwin {
      "aerospace/aerospace.toml".source = ../../modules/files/config/aerospace/aerospace.toml;
      # "aerospace-swipe/config.json".source = ../../modules/files/config/aerospace-swipe/config.json;
      "ghostty/config".source = ../../modules/files/config/ghostty/config;
    };
}
