{ ... }:
let
  drive = import ./constants/drive.nix;
  networking = import ./constants/networking.nix;

  users = import ./constants/users.nix;
  admin = users.admin;
in
{
  services.samba = {
    enable = true;
    openFirewall = false;
    settings = {
      global = {
        "interfaces" = "${networking.apInterface}";
        "security" = "user";
      };
      store = {
        "path" = "/${drive.root}/${drive.storage}";
        "browseable" = "no";
        "read only" = "no";
        "valid users" = "${admin.name}";
      };
    };
  };
}
