let
  user = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHa5ZkCZmgH2SA1S1BolZMm7172xb0AlOzkG1iYYJ32R";

  ca-qb = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKs8Iya0lJk+LHvEks2geAQEARdaun4fTLgRlbmd5eK+";
  nixpi5 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDJ45TIwYypl56pJZ5Lqe4OXhExWSAs84n3wXP8FWU1o";
  ca-lyfe = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOuHmsK8p8diqygxzukYydUY3XY/VuuaC203CmrSc1Fe";
  id-attic = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJssKz+xwWfNM+ZUu5VfuLlZQkMFcqLUhrfnffC1qAZP";
  ca-work = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFW0fbol4QVcMuwvVcFAzKickzXNbAyfet2jjMW3TCXk";
  ca-actual = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAkitZJsJ9+7VACitP/eUjboc2YcvPW4oEp8mXQlwUGv";
  small = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIdgmL6YLhqFF34HSQyn75E+npPNr+7c/ag3/4PptI5c";
  id-tailscale = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEkw9tMqTXBfceR1cos1y0q50kG1PKQAAYyTmV8zi48m";
  id-work = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBAjjdJrxetmLngWl3/1sJ/am08dzMIApJKaPEhqonZz";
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
  # Decryptable by every host running attic-push, plus mac and the
  # "user" key (steven's personal key, used as mac's agenix identity).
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
