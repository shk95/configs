# Apply catalog choices after their input module has merged and checked them.
{
  lib,
  catalog,
}: {
  programs,
  groups,
  extraChannels,
}: let
  selection = id: choice: let
    names = lib.unique choice.preferences;
    # One module per distinct request list. Its contribution and its effects
    # merge in the same order, even when callers import selectPrograms separately.
    applyPreferences = {config, ...}: let
      program = config.providerTools.programs.${id};
      firstRequest = name: lib.findFirst (builtins.elem name) [] config.providerTools.preferenceRequests.${id};
      effect = name: lib.mkIf (program.enable && firstRequest name == names) catalog.${id}.preferences.${name};
    in {
      key = builtins.toJSON ["configs.preferences" id names];
      config = lib.mkMerge ([{providerTools.preferenceRequests.${id} = [names];}] ++ map effect names);
    };
  in {
    imports = lib.optional (names != []) applyPreferences;
    providerTools.programs.${id} =
      builtins.removeAttrs choice ["preferences" "files"]
      // {
        files = lib.mapAttrs (_: lib.filterAttrs (_: value: value != null)) choice.files;
      };
  };
in {
  imports = lib.mapAttrsToList selection programs;
  providerTools = {
    inherit groups;
    channels.extra = extraChannels;
  };
}
