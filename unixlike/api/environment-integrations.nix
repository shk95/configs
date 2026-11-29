# Built-in and host-defined integrations share this registry. Selection settings
# are merged by the host module system after it knows every definition.
{lib}: let
  inherit (lib) mkOption types;
  nativeModules = mkOption {
    type = types.listOf types.deferredModule;
    default = [];
  };
  definition = types.submodule {
    options = {
      targets = mkOption {type = types.nonEmptyListOf (types.enum ["nixos" "darwin" "home"]);};
      graphical = mkOption {
        type = types.bool;
        default = false;
      };
      options = mkOption {
        type = types.attrs;
        default = {};
      };
      modules = mkOption {
        type = types.functionTo (types.submodule {
          options = {
            homeModules = nativeModules;
            systemModules = nativeModules;
          };
        });
      };
    };
  };
in
  mkOption {
    type = types.attrsOf (types.uniq definition);
    default = {};
    description = "Named environment integrations available for host selection.";
    # Check every registration, leaving the native module factory lazy until selected.
    apply = entries:
      assert lib.all (entry:
        builtins.deepSeq entry.targets
        (builtins.isBool entry.graphical && builtins.isAttrs entry.options && lib.isFunction entry.modules))
      (builtins.attrValues entries); entries;
  }
