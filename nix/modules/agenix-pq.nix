# Secrets are encrypted to post-quantum age keys, one per host. Generate it on
# the host before deploying, then add the public half to secrets/keys/:
#   sudo sh -c 'umask 077; mkdir -p /var/lib/agenix; nix shell nixpkgs#age -c age-keygen -pq -o /var/lib/agenix/pq.txt'
{
  age.identityPaths = [ "/var/lib/agenix/pq.txt" ];
}
