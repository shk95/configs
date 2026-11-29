{config, ...}: {
  environmentIntegrations.readline = {
    targets = ["home" "nixos" "darwin"];
    modules = _: {homeModules = [config.modules.homeManager.readline];};
  };

  modules.homeManager.readline = {lib, ...}: {
    programs.readline = {
      enable = lib.mkDefault true;
      # Retain the platform-provided inputrc alongside Home Manager.
      includeSystemConfig = lib.mkDefault true;
    };
  };
}
