{
  lib,
  ...
}:
let
  constants = import ../constants/cloudflared.nix;
in
{
  services.cloudflared = {
    enable = true;
    tunnels."${constants.tunnelId}" = {
      credentialsFile = "/etc/cloudflared/alcyone-cred.json";
      default = "http_status:404";
    };
  };

  # cf tunnel keeps trying to start before local dns server (by dnsmasq)
  systemd.services."cloudflared-tunnel-${constants.tunnelId}" = {
    wants = lib.mkAfter [ "dnsmasq.service" ];
    after = lib.mkAfter [ "dnsmasq.service" ];

    serviceConfig = {
      RestartSec = lib.mkForce "5";
    };
  };
}
