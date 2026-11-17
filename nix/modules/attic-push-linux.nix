{ config, pkgs, ... }:

let
  server = "http://id-attic:8080";
  cache = "homelab";
  watchScript = pkgs.writeShellScript "attic-watch-store" ''
    set -eu
    export HOME="$STATE_DIRECTORY"
    ${pkgs.attic-client}/bin/attic login ${cache} ${server} "$(cat ${config.age.secrets.attic-push-token.path})"
    exec ${pkgs.attic-client}/bin/attic watch-store ${cache}
  '';
in
{
  age.secrets.attic-push-token.file = ../secrets/attic-push-token.age;

  systemd.services.attic-watch-store = {
    description = "Push newly-built store paths to the attic cache";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "tailscaled.service"
    ];
    wants = [ "network-online.target" ];
    # Talk to nix-daemon instead of opening /nix/var/nix/db directly. In direct
    # mode the watcher holds a shared lock on big-lock for its whole lifetime,
    # which blocks anything that needs exclusive access (e.g. nix-env run by
    # switch-to-configuration) and wedges deploys.
    environment.NIX_REMOTE = "daemon";
    serviceConfig = {
      ExecStart = watchScript;
      Restart = "on-failure";
      RestartSec = 10;
      StateDirectory = "attic-watch-store";
    };
  };
}
