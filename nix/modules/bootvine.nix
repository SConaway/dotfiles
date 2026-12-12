# bootvine: a live tree of boot (and shutdown) jobs instead of scrolling
# messages. https://codeberg.org/wvhulle/bootvine
{
  pkgs,
  lib,
  inputs,
  ...
}:

{
  imports = [ "${inputs.bootvine}/nix/nixos-module.nix" ];

  services.bootvine.enable = true;

  # It draws with the console font, which is tiny on a 4K panel by default.
  console = {
    earlySetup = true;
    font = lib.mkDefault "ter-u32n";
    packages = [ pkgs.terminus_font ];
  };
}
