{
  ...
}:
let
  constants = import ../constants/cloudflared.nix;
in
{
  services.cloudflared = {
    enable = true;
    tunnels."${constants.tunnelId}" = {
      credentialsFile = "/etc/cloudflared/forgejo-cred.json";
      default = "http_status:404";
    };
  };
}
