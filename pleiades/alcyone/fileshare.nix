{ ... }:
let
  constants = import ./constants/fileshare.nix;
  drive = import ./constants/drive.nix;
  networking = import ./constants/networking.nix;
  cfd = import ./constants/cloudflared.nix;

  users = import ./constants/users.nix;
  admin = users.admin;
in
{
  imports = [
    ./modules/cloudflared.nix
  ];

  services = {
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

    cloudflared = {
      tunnels."${cfd.tunnelId}" = {
        ingress = {
          # "" = "";
        };
      };
    };
  };
}
