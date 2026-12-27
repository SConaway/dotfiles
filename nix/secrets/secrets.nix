let
  # Post-quantum age recipients, one file per machine in ./keys. "user" is
  # steven's personal key, used as mac's agenix identity. age can't mix these
  # with SSH recipients in one file.
  key = name: builtins.replaceStrings [ "\n" ] [ "" ] (builtins.readFile (./keys + "/${name}.pub"));

  user = key "user";
  ca-qb = key "ca-qb";
  nixpi5 = key "nixpi5";
  ca-lyfe = key "ca-lyfe";
  id-attic = key "id-attic";
  ca-work = key "ca-work";
  ca-actual = key "ca-actual";
  small = key "small";
  id-tailscale = key "id-tailscale";
  id-work = key "id-work";
in
{
  "ca-qb/wireguard.age".publicKeys = [
    ca-qb
    user
  ];
  "nixpi5/wifi-psk.age".publicKeys = [
    nixpi5
    user
  ];
  "id-attic/atticd-jwt.age".publicKeys = [
    id-attic
    user
  ];
  # Decryptable by every host running attic-push, plus mac.
  "attic-push-token.age".publicKeys = [
    ca-work
    small
    ca-lyfe
    ca-actual
    id-tailscale
    id-work
    id-attic
    user
  ];
}
