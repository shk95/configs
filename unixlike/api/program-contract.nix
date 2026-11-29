{
  lib,
  catalog,
  channels,
}: let
  schema = import ./selection-options.nix {inherit lib;};
  groupNames = lib.unique (map (program: program.group) (builtins.attrValues catalog));
  programOptions = (import ./program-choices.nix {inherit lib;}).programFields [];
  optionType = option:
    {type = option.type.name;}
    // lib.optionalAttrs (option.type.name == "nullOr") {
      elementType = option.type.nestedTypes.elemType.name;
    };
  withDefault = option: optionType option // {inherit (option) default;};
  sorted = lib.sort builtins.lessThan;
in {
  optionsPrefix = "providerTools";
  catalog = "lib.programCatalog";
  definition = "lib.defineProgram";
  extension = "lib.extend";
  application = "lib.selectPrograms";
  inventory = "config.providerTools.inventory";
  precedence = ["program" "group"];
  channels = lib.mapAttrs (_: channel: ({inherit (channel) platforms defaultVersion requires;} // lib.optionalAttrs (channel ? ownerProgram) {inherit (channel) ownerProgram;})) channels;
  groups = lib.genAttrs groupNames (name: withDefault (schema.group name));
  programOptions = {
    enable = withDefault programOptions.enable;
    capture = withDefault programOptions.capture;
    provider = withDefault programOptions.provider;
    version = withDefault programOptions.version // {channels = builtins.attrNames (lib.filterAttrs (_: channel: channel.defaultVersion != null) channels);};
  };
  programs = lib.mapAttrs (_: program:
    {
      inherit (program) group;
      platforms = sorted program.platforms;
      requiredClasses = sorted program.requiredClasses;
      suppliers = builtins.attrNames program.providers;
      supplierPlatforms = lib.mapAttrs (_: supplier: sorted supplier.platforms) program.providers;
    }
    // lib.optionalAttrs (program.channels != []) {inherit (program) channels;}
    // lib.optionalAttrs (program ? executables) {inherit (program) executables;}
    // lib.optionalAttrs (program.files != {}) {
      files = lib.mapAttrs (_: file:
        if file ? adapter
        then {
          mode = null;
          modes = ["editable"];
        }
        else {mode = file.mode or "symlink";})
      program.files;
    }
    // lib.optionalAttrs ((program.preferences or {}) != {}) {preferences = builtins.attrNames program.preferences;}
    // lib.optionalAttrs (program.defaults != {}) {inherit (program) defaults;})
  catalog;
}
