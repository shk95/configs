{host, ...}: {
  networking.hostName = host.name;
  users.users.${host.user}.isNormalUser = true;
  fileSystems."/" = {
    device = "/dev/disk/by-label/example";
    fsType = "ext4";
  };
  boot.loader.grub.enable = false;
}
