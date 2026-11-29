_: {
  modules.homeManager.darwin = {
    config,
    lib,
    ...
  }: let
    user = config.providerIdentity.user;
  in {
    options.providerDarwin = {
      homebrew = lib.mkOption {
        type = lib.types.attrs;
        readOnly = true;
        internal = true;
        description = "Effective package names from the Darwin system configuration.";
      };
      appSettings.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
      };
    };
    config.home.username = user;
  };
}
