{ config, ... }:
let
  constants = import ./constants/drive.nix;
  users = import ./constants/users.nix;
  groups = users.groups;
in
{
  fileSystems = {
    "/${constants.root}/${constants.main}" = {
      device = "/dev/disk/by-label/${constants.main}";
      fsType = "ext4";
      options = [
        "nofail"
        "x-systemd.automount"
        "x-systemd.device-timeout=5s"
      ];
    };

    "/${constants.root}/${constants.storage}" = {
      device = "/dev/disk/by-label/${constants.storage}";
      fsType = "ntfs";
      options = [
        "nofail"
        "x-systemd.automount"
        "x-systemd.device-timeout=5s"
        "x-systemd.idle-timeout=60s"
        "uid=${toString config.users.users.${users.admin.name}.uid}"
        "gid=${toString config.users.groups.${groups.store.name}.gid}" # drive is shared between the group (see d and f mask below)
        "dmask=002"
        "fmask=0113"
      ];
    };
  };
}
