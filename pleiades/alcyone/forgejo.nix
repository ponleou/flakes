{
  lib,
  pkgs,
  config,
  domain,
  ...
}:
let
  forgejoSrv = config.services.forgejo.settings.server;

  drive = import ./constants/drive.nix;
  constants = import ./constants/forgejo.nix;
in
{
  services = {
    cloudflared = {
      enable = true;
      tunnels."43d5048d-84d0-46b5-9029-16906ec0cd1a" = {
        credentialsFile = "/etc/cloudflared/forgejo-cred.json";
        default = "http_status:404";
        ingress = {
          "forge.${domain.apex}" = "http://localhost"; # pointing to nginx
          "ssh.${domain.apex}" = "ssh://localhost:${toString constants.sshPort}";
        };

      };
    };

    nginx = {
      enable = true;
      recommendedProxySettings = true;
      virtualHosts.${forgejoSrv.DOMAIN} = {
        # cloudflares gonna do TLS
        listen = [
          {
            addr = "localhost";
            port = 80;
          }
        ];
        locations."/" = {
          proxyPass = "http://localhost:${toString constants.anubisPort}";
        };
      };
    };

    anubis = {
      instances.forgejo = {
        enable = true;
        settings = {
          BIND_NETWORK = "tcp";
          BIND = "localhost:${toString constants.anubisPort}";
          TARGET = "http://localhost:${toString forgejoSrv.HTTP_PORT}";
          CUSTOM_REAL_IP_HEADER = "CF-Connecting-IP"; # using with cloudflare tunnel
          COOKIE_EXPIRATION_TIME = "12h";
        };
        policy = {
          extraBots = [
            # special permission: allow bypass for fetching raw files on anything under "host" branch
            {
              name = "allow-raw-host-branch";
              action = "ALLOW";
              path_regex = "^/[^/]+/[^/]+/raw/branch/host/.*$";
            }
            {
              name = "allow-git-smart-http";
              action = "ALLOW";
              expression = {
                all = [
                  ''
                    (
                      userAgent.startsWith("Git/") ||
                      userAgent.startsWith("git/") ||
                      userAgent.contains("libgit") ||
                      userAgent.startsWith("go-git") ||
                      userAgent.startsWith("JGit/") ||
                      userAgent.startsWith("JGit-")
                    )
                  ''
                  ''"Accept-Encoding" in headers''
                  ''headers["Accept-Encoding"].contains("gzip")''
                  ''
                    (
                      path.endsWith("/info/refs") ||
                      path.endsWith("/git-upload-pack") ||
                      path.endsWith("/git-receive-pack") ||
                      path.endsWith("/git-upload-archive")
                    )
                  ''
                ];
              };
            }
            # upstream's git client policy still blocks my clone :/
            { import = "(data)/clients/git.yaml"; }
            { import = "(data)/meta/default-config.yaml"; } # manually importing the default config so the git config comes first
          ];
          useDefaultBotRules = false; # this imports the `default-config.yaml`, but places it first, so we disable it
        };
      };
    };

    forgejo = {
      enable = true;
      database.type = "postgres";
      stateDir = "/${drive.root}/${drive.main}/lib/forgejo";
      lfs.enable = true; # by default, large files go to {stateDir}/data/lfs
      settings = {
        server = {
          DOMAIN = "forge.${domain.apex}";
          ROOT_URL = "https://${forgejoSrv.DOMAIN}/";
          HTTP_PORT = constants.port;

          # NOTE: ssh over cloudflare tunnels doesnt work natively
          # add:
          # Host forge.ponleou.cc
          #    HostName ssh.ponleou.cc
          #    ProxyCommand /usr/bin/cloudflared access ssh --hostname %h
          # to .ssh/config on client
          SSH_LISTEN_PORT = constants.sshPort;
          START_SSH_SERVER = true;

          LANDING_PAGE = "explore";
        };
        service.DISABLE_REGISTRATION = true; # TODO: temporary allow to create admin user (first user is admin)
        actions = {
          ENABLED = true;
          DEFAULT_ACTIONS_URL = "github";
        };
        ui = {
          DEFAULT_THEME = "catppuccin-rosewater-auto";
          THEMES = "catppuccin-rosewater-auto,catppuccin-flamingo-auto,catppuccin-pink-auto,catppuccin-mauve-auto,catppuccin-red-auto,catppuccin-maroon-auto,catppuccin-peach-auto,catppuccin-yellow-auto,catppuccin-green-auto,catppuccin-teal-auto,catppuccin-sky-auto,catppuccin-sapphire-auto,catppuccin-blue-auto,catppuccin-lavender-auto";
        };
      };
    };

    # pin postgresql to v17 (what forgejo initially uses when first deployed, too lazy to migrate to newer version)
    postgresql = {
      enable = true;
      package = pkgs.postgresql_17;
    };
  };

  # cf tunnel keeps trying to start before local dns server (by dnsmasq)
  systemd.services."cloudflared-tunnel-43d5048d-84d0-46b5-9029-16906ec0cd1a" = {
    wants = lib.mkAfter [ "dnsmasq.service" ];
    after = lib.mkAfter [ "dnsmasq.service" ];

    serviceConfig = {
      RestartSec = lib.mkForce "5";
    };
  };

  systemd.tmpfiles.rules = [
    "d '${config.services.forgejo.customDir}/public' - forgejo forgejo - -"
    "d '${config.services.forgejo.customDir}/public/assets' - forgejo forgejo - -"
    "C+ '${config.services.forgejo.customDir}/public/assets/css' - forgejo forgejo - ${./static/forgejo/css}"
    "C+ '${config.services.forgejo.customDir}/templates' - forgejo forgejo - ${./static/forgejo/templates}"
  ];
}
