# Project the evaluated host's choices; native inventory records package
# declarations, which need not identify the preference that requested them.
{
  lib,
  home,
  inventory,
  catalog,
  environment,
  root,
}: let
  cfg = home.providerTools;
  relative = value: lib.removePrefix (toString root + "/") (toString value);
  # Keep typed integration values usable in JSON reports across checkouts.
  reportSetting = value:
    if builtins.isPath value
    then relative value
    else if builtins.isFunction value
    then {_type = "function";}
    else if lib.isDerivation value
    then toString value
    else if builtins.isList value
    then map reportSetting value
    else if builtins.isAttrs value
    then lib.mapAttrs (_: reportSetting) value
    else value;
  program = id: choice: let
    row = cfg.catalogInventory.${id};
    files = lib.mapAttrs (_: file:
      lib.filterAttrs (_: value: value != null) {
        inherit (file) mode;
        source =
          if file.source == null
          then null
          else relative file.source;
      })
    choice.files;
  in {
    explicit =
      if choice.explicitEnable
      then choice.enable
      else null;
    inherit (choice) enable requested provider version preferences capture;
    appliedPreferences = lib.optionals choice.enable choice.preferences;
    inherit (catalog.${id}) group;
    inherit (row) supported available selected requiredBy;
    reason = row.selectionReason;
    groupSelected = cfg.groups.${catalog.${id}.group};
    supply =
      if choice.requested
      then {
        inherit (row) identifier requestedVersion lockedVersion;
      }
      else null;
    inherit files;
    managedFiles = cfg.managedProgramFiles.${id} or {};
  };
  native = builtins.filter (row: row.source != "catalog") inventory;
in {
  environment = environment // {integrations = reportSetting environment.integrations;};
  integrations = builtins.attrNames environment.integrations;
  channels = cfg.channels.active;
  channelRequests = lib.genAttrs cfg.channels.active (name: {
    explicit = builtins.elem name cfg.channels.extra;
    programs = map (request: request.id) cfg.channels.requests.${name};
  });
  groups = builtins.attrNames (lib.filterAttrs (_: enabled: enabled) cfg.groups);
  programs = lib.mapAttrs program cfg.programs;
  nativePackages = lib.mapAttrs (_: packages:
    map (row: {
      inherit (row) source provider identifier kind lockedVersion;
      declaration = relative row.owner;
    })
    packages) (builtins.groupBy (row: row.id) native);
}
