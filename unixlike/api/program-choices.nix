# The public host selection is typed against the final catalog.
{
  lib,
  partial ? false,
}: let
  inherit (lib) types mkOption;
  fileSchema = import ./files/schema.nix;
  selection = import ./selection-options.nix {inherit lib;};
  optional = type:
    mkOption {
      type = types.nullOr type;
      default = null;
    };
  fileChoices = id: files:
    mkOption {
      default = {};
      type = types.attrsOf (types.submodule {
        options = {
          mode = optional (types.enum fileSchema.modes);
          source = optional (types.addCheck types.path fileSchema.validSource);
        };
      });
      apply = values: let
        unknown = builtins.attrNames (builtins.removeAttrs values (builtins.attrNames files));
      in
        if unknown == []
        then
          lib.mapAttrs (name: value:
            if files.${name} ? adapter && (value.mode != null || (!partial && value.source != null)) && value.mode != "editable"
            then throw "programs.${id}.files.${name}: select editable mode for adapter-managed settings"
            else value)
          values
        else throw "Unknown file programs.${id}.files.${builtins.head unknown}";
    };
  programFields = suppliers: let
    base = selection.program {
      inherit suppliers;
      enable = false;
      provider = null;
    };
  in {
    inherit (base) version;
    enable = optional types.bool;
    capture = optional types.bool;
    provider = optional base.provider.type;
  };
  programs = catalog:
    mkOption {
      default = {};
      type = types.attrsOf (types.submodule ({name, ...}: let
        entry = catalog.${name} or (throw "Unknown program ${name}");
      in {
        options =
          programFields (builtins.attrNames entry.providers)
          // {
            preferences = mkOption {
              type = types.listOf (types.enum (builtins.attrNames entry.preferences));
              default = [];
            };
            files = fileChoices name entry.files;
          };
      }));
      apply = values: let
        checked = lib.mapAttrs (id: choice:
          if builtins.hasAttr id catalog
          then lib.filterAttrs (_: value: value != null) choice
          else throw "Unknown program ${id}")
        values;
      in
        builtins.deepSeq checked checked;
    };
in {inherit fileChoices programs programFields;}
