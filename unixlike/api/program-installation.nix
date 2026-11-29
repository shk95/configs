# Install the program itself for direct selections and channel prerequisites.
{
  lib,
  catalog,
  installs,
}: target: {
  home,
  pkgs,
  ...
} @ args:
lib.concatLists (lib.mapAttrsToList (id: providers:
    lib.mapAttrsToList (provider: install: let
      choice = home.providerTools.programs.${id};
    in
      lib.mkIf (builtins.elem pkgs.stdenv.hostPlatform.system catalog.${id}.providers.${provider}.platforms && choice.requested && choice.provider == provider) (install.${target} args))
    (lib.filterAttrs (_: install: install ? ${target}) providers))
installs)
