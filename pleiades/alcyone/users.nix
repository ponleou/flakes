{ pubkeys, ... }:
let
  constants = import ./constants/users.nix;
  admin = constants.admin;
  groups = constants.groups;
in
{
  users.groups.${groups.store.name} = {
    gid = groups.store.gid;
  };

  users.users.${admin.name} = {
    isNormalUser = true;
    group = "${admin.group}";
    extraGroups = [
      "networkmanager"
      "wheel"
      "video"
      groups.store.name
    ];
    openssh.authorizedKeys.keys = [
      pubkeys.masterkey
      pubkeys.alcyone
    ];
    initialPassword = "";
    uid = admin.uid; # pinned cus mounted ntfs drives in drive.nix
  };
}
