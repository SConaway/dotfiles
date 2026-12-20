{
  config,
  lib,
  pkgs,
  ...
}:

{
  programs.zsh = {
    enable = true;

    # handle these in my shell config itself
    enableCompletion = false;

    initContent = ''
      # zmodload zsh/zprof
      # Powerlevel10k
      source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
      source ${../../../shell/p10k.zsh}

      # Source zshrc (minus the atuin init which HM handles)
      ${builtins.readFile ../../../shell/zshrc}

      ${lib.optionalString (pkgs ? zsh-patina) ''eval "$(cd ~ && zsh-patina activate)"''}

      # zprof
    '';
  };

  # Atuin managed by Home Manager
  programs.atuin = {
    enable = true;
    enableZshIntegration = true;
    # We link the config file directly below, so no need to map settings here individually
  };

  # Link the atuin config file directly
  xdg.configFile."atuin/config.toml".source = ../../modules/files/config/atuin/config.toml;
}
