# The CLI can be selected independently of managing programs through mise.
import ../../../api/define-program.nix {
  id = "mise";
  group = "package-managers";
  supply = {
    executables = ["mise"];

    providers.nix.identifier = "mise";
  };
  modules.homeManager.shared = {
    config,
    pkgs,
    lib,
    ...
  }: {
    home.packages = lib.optional config.providerTools.programs.mise.nixSelected pkgs.mise;
  };
  channels.mise = {
    defaultVersion = "latest";
    commands = ["mise"];
    executable = {
      config,
      name,
      ...
    }: "${config.xdg.dataHome}/mise/shims/${name}";
    home = {
      requests,
      pkgs,
      lib,
      config,
      ...
    }: let
      shims = "${config.xdg.dataHome}/mise/shims";
      tools = lib.mapAttrs (name: entries: let
        versions = lib.unique (map (r: r.version) entries);
      in
        if builtins.length versions == 1
        then builtins.head versions
        else throw "mise: conflicting versions for ${name}") (builtins.groupBy (r: r.supply.identifier) requests);
      fragment = (pkgs.formats.toml {}).generate "provider-tools.toml" {
        inherit tools;
        settings = {
          # External release layouts evolve independently of the Nix-supplied
          # mise binary. Resolve these explicit aqua IDs from current metadata.
          aqua.baked_registry = false;
          experimental = false;
          lockfile = false;
          self_update.auto = false;
          tool_update.global_auto = false;
          upgrade.auto_prune = false;
        };
      };
    in {
      xdg.configFile."mise/conf.d/10-provider.toml".source = fragment;
      # Append shims; don't install a prompt hook that prepends mutable tools.
      programs = {
        zsh.initContent = lib.mkOrder 1100 ''
          path=("''${(@)path:#${shims}}" "${shims}")
        '';
        fish.shellInit = lib.mkIf config.programs.fish.enable (lib.mkOrder 1100 ''
          begin
            set -l mise_shims ${lib.escapeShellArg shims}
            set -l path_without_shims
            for entry in $PATH
              if test "$entry" != "$mise_shims"
                set -a path_without_shims "$entry"
              end
            end
            set -gx PATH $path_without_shims "$mise_shims"
          end
        '');
        nushell.extraEnv = lib.mkIf config.programs.nushell.enable (lib.mkOrder 1100 ''
          let mise_shims = ${lib.hm.nushell.toNushell {} shims}
          $env.PATH = ($env.PATH | where {|entry| $entry != $mise_shims } | append $mise_shims)
        '');
      };
    };
    activate = {
      requests,
      tools,
      config,
      pkgs,
      lib,
      ...
    }: let
      fragment = config.xdg.configFile."mise/conf.d/10-provider.toml".source;
      emptySystem = pkgs.writeText "provider-empty-mise-system.toml" "";
      names = lib.unique (map (r: r.supply.identifier) requests);
    in
      lib.optionalString (requests != []) ''
        if [ -z "''${DRY_RUN_CMD:-}" ]; then
          # Only declared tools: ignore project/local configs during this step.
          # With no explicit tool@latest, install reuses matching installations.
          if ! MISE_GLOBAL_CONFIG_FILE=${fragment} MISE_SYSTEM_CONFIG_FILE=${emptySystem} MISE_LOCKFILE=false \
            ${lib.escapeShellArg tools.mise} --cd / install; then
            echo ${lib.escapeShellArg "mise: failed to install declared tools: ${lib.concatStringsSep ", " names}"} >&2
            exit 1
          fi
        fi
      '';
  };
}
