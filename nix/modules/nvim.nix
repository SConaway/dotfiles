{
  config,
  lib,
  pkgs,
  ...
}:

{
  # List packages installed in system profile.
  environment.systemPackages =
    with pkgs;
    [
      cargo
      deadnix
      fd
      go
      lazygit
      neovim
      nixd
      nodejs
      ripgrep
      rustc
      statix
      tree-sitter
      # tree-sitter-grammars
    ]
    # nvim-treesitter compiles parsers. macOS already has clang from Xcode.
    ++ lib.optional stdenv.hostPlatform.isLinux gcc;
}
