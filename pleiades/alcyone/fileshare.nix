{ config, ... }:
let
  constants = import ./constants/fileshare.nix;
  drive = import ./constants/drive.nix;
  networking = import ./constants/networking.nix;
  cfd = import ./constants/cloudflared.nix;

  users = import ./constants/users.nix;
  admin = users.admin;
  groups = users.groups;
in
{
  imports = [
    ./modules/cloudflared.nix
    ./modules/nginx.nix
  ];

  services = {

    # local smb
    samba = {
      enable = true;
      openFirewall = false;
      settings = {
        global = {
          "interfaces" = "${networking.apInterface}";
          "security" = "user";
          "client smb encrypt" = "required";
        };
        store = {
          "path" = "/${drive.root}/${drive.storage}";
          "browseable" = "no";
          "read only" = "no";
          "valid users" = "${admin.name}";
        };
      };
    };

    # tunneled copyparty
    copyparty = {
      enable = true;
      user = "copyparty";
      group = groups.store.name;
      settings = {
        i = "127.0.0.1";
        p = constants.copypartyPort;
        xff-hdr = "cf-connecting-ip"; # so it will work with cf tunnel
        xf-proto = "x-cf-proto"; # NOTE: value is passed by nginx settings (read nginx below)
        rproxy = 1;
        ah-alg = "argon2";

        no-sb-md = true; # WARN: might be dangerous but it allows readme gifs to render in preview
        ui-nosrvi = true; # hides the header sth sth blocking
        html-head = "<link rel='stylesheet' href='https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.1/css/all.min.css'>";
        js-browser = "/static/public/white-gold.js"; # its a url hosted from the static volume
        css-browser = "/static/public/white-gold-catppuccin.css"; # its a url hosted from the static volume
        # NOTE: if you want to change accent, change it directly in the css file in --ACCENT_NAME
      };
      accounts = {
        ${admin.name}.passwordFile = "/etc/copyparty/${admin.name}_password"; # TODO: set password (and check copyparty logs for the hashed password to replace)
      };
      volumes = {
        "/" = {
          path = "/${drive.root}/${drive.storage}";
          access = {
            A = "${admin.name}";
          };
        };
        "/static/public" = {
          path = "/${drive.root}/${drive.storage}/.copyparty/public";
          access = {
            r = "*";
          };
        };
      };
    };

    nginx = {
      virtualHosts."${constants.copypartySubdomain}.${cfd.domainApex}" = {
        # cloudflares gonna do TLS
        listen = [
          {
            addr = "localhost";
            port = 80;
          }
        ];
        locations."/" = {
          proxyPass = "http://localhost:${toString constants.anubisPort}";

          # manually adding proto as https since copyparty needs it to resolve cors (nginx overwrites to http)
          # cloudflare handles https/tls so its fine
          extraConfig = ''
            proxy_set_header X-CF-Proto https;
          '';
        };
      };
    };

    anubis = {
      instances.copyparty = {
        enable = true;
        settings = {
          BIND_NETWORK = "tcp";
          BIND = "localhost:${toString constants.anubisPort}";
          TARGET = "http://localhost:${toString constants.copypartyPort}";
          CUSTOM_REAL_IP_HEADER = "CF-Connecting-IP"; # using with cloudflare tunnel
          COOKIE_EXPIRATION_TIME = "1h";
        };
        policy = {
          useDefaultBotRules = true;
        };
      };
    };

    cloudflared = {
      tunnels."${cfd.tunnelId}" = {
        ingress = {
          "${constants.copypartySubdomain}.${cfd.domainApex}" = "http://localhost"; # pointing to nginx
        };
      };
    };
  };

  # clear the directory and recreate the public files again (the directory can be touched by users, so reset on rebuild)
  # WARN should this use volumes."/static/public".path instead?
  systemd.tmpfiles.rules = [
    # cleanup
    "R '${config.services.copyparty.volumes."/".path}/.copyparty/public' - - - - -"
    "R '${config.services.copyparty.volumes."/".path}/.copyparty' - - - - -"
    # copying public
    "d '${config.services.copyparty.volumes."/".path}/.copyparty' - - - - -"
    "C+ '${config.services.copyparty.volumes."/".path}/.copyparty/public' - - - - ${./public/copyparty}"
  ];
}
