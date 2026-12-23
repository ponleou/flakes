{ pubkeys, ... }:
let
  constants = import ./constants/users.nix;
  admin = constants.admin;
in
{
  users.users.${admin.name} = {
    isNormalUser = true;
    group = "${admin.group}";
    extraGroups = [
      "networkmanager"
      "wheel"
      "video"
    ];
    openssh.authorizedKeys.keys = [
      pubkeys.masterkey
      pubkeys.alcyone
    ];
    initialPassword = "";
    uid = admin.uid; # pinned cus mounted ntfs drives in drive.nix
  };
}
