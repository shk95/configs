# INV unixlike/typed-identity
{lib, ...}: let
  identityField = lib.mkOption {
    type = lib.types.str;
    readOnly = true;
  };
  systemIdentity = {environmentIdentity, ...}: {
    options.providerIdentity.user = identityField;
    config.providerIdentity.user = environmentIdentity.user;
  };
in {
  modules = {
    nixos.environment = systemIdentity;
    darwin.environment = systemIdentity;
    homeManager.shared = {environmentIdentity, ...}: {
      options.providerIdentity = {
        user = identityField;
        gitName = identityField;
        gitEmail = identityField;
      };
      config.providerIdentity = {
        inherit (environmentIdentity) user;
        gitName = environmentIdentity.git.name;
        gitEmail = environmentIdentity.git.email;
      };
    };
  };
}
