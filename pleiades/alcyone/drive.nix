{ config, ... }:
let
  constants = import ./constants/drive.nix;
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
        "uid=${toString config.users.users.star.uid}"
        "gid=${toString config.users.groups.users.gid}"
        "umask=022"
      ];
    };
  };
}
