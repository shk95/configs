{config, ...}: {
  environmentIntegrations.sshClient = {
    targets = ["home" "nixos" "darwin"];
    modules = _: {homeModules = [config.modules.homeManager.sshClient];};
  };

  modules.homeManager.sshClient = _: {
    # Include host-owned SSH snippets; keys and known_hosts stay with the host.
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      includes = [
        "~/.ssh/config.d/*.conf"
      ];
    };
  };
}
