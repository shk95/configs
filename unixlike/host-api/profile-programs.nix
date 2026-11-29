# Host profiles own catalog requests, including when a native module can see
# the underlying standalone provider options.
{
  lib,
  supply,
  programs,
  groups,
  channels,
}: {options, ...}: let
  origin = toString ./profile-programs.nix;
  supplyFile = toString ../api/program-supply.nix;
  guarded = path: providerFiles:
    lib.mkOption {
      apply = value: let
        option = lib.getAttrFromPath path options.providerTools;
        allowed = definition:
          builtins.elem definition.file ([origin] ++ providerFiles)
          || (option.highestPrio == (lib.mkOptionDefault null).priority && definition.value == option.default);
        outside = lib.findFirst (definition: !(allowed definition)) null option.definitionsWithLocations;
      in
        if outside == null
        then value
        else if path == ["classes"]
        then throw "${outside.file}: select environment contexts in a host profile instead of setting providerTools.classes"
        else throw "${outside.file}: select providerTools.${lib.concatStringsSep "." path} through a host profile";
    };
  applyPrograms = import ../api/apply-programs.nix {
    inherit lib;
    catalog = supply.programCatalog;
  };
in {
  _file = origin;
  imports = [
    (applyPrograms {
      inherit programs groups;
      extraChannels = channels.extra;
    })
  ];
  options.providerTools = {
    classes = guarded ["classes"] [supplyFile (toString ../modules/environments/default.nix)];
    programs = guarded ["programs"] [supplyFile];
    groups = lib.mapAttrs (name: _: guarded ["groups" name] []) supply.contract.programSelection.groups;
    channels.extra = guarded ["channels" "extra"] [];
    preferenceRequests = guarded ["preferenceRequests"] [];
  };
}
