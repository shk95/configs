# Read the winning definitions from the same module evaluation as the host.
{
  lib,
  options,
  root,
}: let
  relative = file: lib.removePrefix (toString root + "/") (toString file);
  files = definitions: lib.unique (map (def: relative def.file) definitions);
  groups = lib.zipAttrsWith (group: defs: let
    merged = lib.modules.mergeDefinitions ["groups" group] lib.types.bool defs;
  in
    files merged.defsFinal) (map (def:
    lib.mapAttrs (_: value: {
      inherit (def) file;
      inherit value;
    })
    def.value)
  options.groups.definitionsWithLocations);
  program = _: {
    cfg,
    opt,
  }: {
    enable = lib.optionals (cfg.enable != null) (files opt.enable.definitionsWithLocations);
    preferences = lib.zipAttrsWith (_: lib.unique) (map (def: let
      # List elements can themselves be conditional. Let their option type
      # resolve them before attributing each surviving preference to its file.
      names = opt.preferences.type.merge opt.preferences.loc [def];
    in
      lib.genAttrs names (_: relative def.file))
    opt.preferences.definitionsWithLocations);
  };
in {
  inherit groups;
  programs = lib.modules.mapAttrsOfSubmodule program options.programs;
}
