{host, ...}: {
  system.primaryUser = host.user;

  users.users.${host.user}.home = "/Users/${host.user}";
}
