programSupply: {
  lib,
  config,
  ...
}: let
  inherit (lib) mkOption types;
  integrations = config.supply.environmentIntegrations;
in {
  config.supply =
    if config.extraPrograms == [] && config.programExtensions == {} && config.extraIntegrations == {}
    then programSupply
    else
      programSupply.extend {
        integrations = config.extraIntegrations;
        programs = config.extraPrograms;
        extensions = config.programExtensions;
      };
  options = {
    supply = mkOption {
      type = types.raw;
      internal = true;
      readOnly = true;
    };
    programs = (import ../api/program-choices.nix {inherit lib;}).programs config.supply.programCatalog;
    channels = {
      extra = mkOption {
        type = types.listOf (types.enum (builtins.attrNames config.supply.channels));
        default = [];
      };
    };
    programExtensions = mkOption {
      type = types.attrsOf (types.submodule {
        options = {
          channels = mkOption {
            type = types.attrsOf types.raw;
            default = {};
          };
          executables = mkOption {
            type = types.listOf types.str;
            default = [];
          };
          defaults = mkOption {
            type = types.attrsOf types.str;
            default = {};
          };
          providers = mkOption {
            type = types.attrsOf types.raw;
            default = {};
          };
          files = mkOption {
            type = types.attrsOf types.raw;
            default = {};
          };
          preferences = mkOption {
            type = types.attrsOf types.raw;
            default = {};
          };
        };
      });
      default = {};
    };
    groups = mkOption {
      type = types.attrsOf types.bool;
      default = {};
      apply = groups: let
        known = config.supply.contract.programSelection.groups;
        unknown = builtins.filter (name: !(known ? ${name})) (builtins.attrNames groups);
      in
        if unknown == []
        then groups
        else throw "groups.${builtins.head unknown}: unknown program group";
    };
    extraIntegrations = mkOption {
      type = types.attrsOf types.raw;
      default = {};
      description = "Host-owned definitions to register alongside built-in environment integrations.";
    };
    extraPrograms = mkOption {
      type = types.listOf (types.either types.path types.attrs);
      default = [];
    };
    system = mkOption {type = types.str;};
    user = mkOption {type = types.str;};
    git = mkOption {
      type = types.submodule {
        options = {
          name = mkOption {type = types.str;};
          email = mkOption {type = types.str;};
        };
      };
    };
    homeDirectory = mkOption {
      type = types.nullOr types.str;
      default = null;
    };
    environment = mkOption {
      default = {};
      type = types.submodule {
        options = {
          integrations = mkOption {
            type = types.submodule {
              options = lib.mapAttrs (_: integration:
                mkOption {
                  type = types.nullOr (types.submodule {inherit (integration) options;});
                  default = null;
                })
              integrations;
            };
            apply = lib.filterAttrs (_: settings: settings != null);
            default = {};
          };
          wsl = mkOption {
            type = types.bool;
            default = false;
          };
          graphical = mkOption {
            type = types.bool;
            default = false;
          };
        };
      };
    };
    systemModules = mkOption {
      type = types.listOf types.deferredModule;
      default = [];
    };
    homeModules = mkOption {
      type = types.listOf types.deferredModule;
      default = [];
    };
  };
}
