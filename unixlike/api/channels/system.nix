# Connect a managed user's already-resolved requests to the system evaluator.
{
  channels,
  installModules,
}: target: user: {
  config,
  lib,
  pkgs,
  ...
}: let
  home = config.home-manager.users.${user};
  plan = home.providerTools.channels;
  adapters = lib.filterAttrs (_: channel: channel.${target} != null) channels;
in {
  config = lib.mkMerge (lib.mapAttrsToList (name: channel:
      lib.mkIf (builtins.elem pkgs.stdenv.hostPlatform.system channel.platforms && builtins.elem name plan.active)
      (channel.${target} ({
          inherit config home pkgs lib;
          requests = plan.requests.${name};
        }
        // lib.optionalAttrs (channel.requires != {}) {
          tools = plan.tools.${name};
        })))
    adapters
    ++ installModules target {inherit config home pkgs lib;}
    ++ [{environment.systemPackages = home.providerTools.systemPackages;}]);
}
