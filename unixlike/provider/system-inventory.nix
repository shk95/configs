# INV unixlike/tool-supply-ownership
{programLibrary}: darwin: user: {
  config,
  lib,
  options,
  ...
}: let
  home = config.home-manager.users.${user};
  # Read the merged system options so disabled Homebrew and host overrides
  # determine which declared packages the provider actually supplies.
  brew = {
    brews = lib.optionals (darwin && config.homebrew.enable) (map (item: item.name or item) config.homebrew.brews);
    casks = lib.optionals (darwin && config.homebrew.enable) (map (item: item.name or item) config.homebrew.casks);
    masApps = lib.optionalAttrs (darwin && config.homebrew.enable) config.homebrew.masApps;
  };
  extra = provider: kind: identifier: owner: {
    id = identifier;
    inherit kind provider identifier owner;
    deployment = "system";
    supported = true;
    selected = true;
    requestedVersion = null;
    lockedVersion = null;
    installedVersion = null;
    source = "native-system";
  };
  channels = home.providerTools.channels;
  declaredBrew = kind: map (r: r.supply.identifier) (builtins.filter (r: r.supply.kind == kind) channels.requests.homebrew);
  target =
    if darwin
    then "darwin"
    else "nixos";
  brewExtras =
    map (name: extra "homebrew" "formula" name "homebrew.brews") (lib.subtractLists (declaredBrew "formula") brew.brews)
    ++ map (name: extra "homebrew" "cask" name "homebrew.casks") (lib.subtractLists (declaredBrew "cask") brew.casks)
    ++ lib.mapAttrsToList (name: id: (extra "mas" "program" (toString id) "homebrew.masApps") // {id = name;}) brew.masApps;
  declaredSystemNames = map (row: row.packageName) (builtins.filter
    (row: row.source == "catalog" && row.deployment == "system" && row.selected)
    home.providerTools.inventory);
  systemPackages = lib.concatMap (definition:
    map (p:
      (extra "nix" "program" (lib.getName p) definition.file) // {lockedVersion = p.version or null;})
    (builtins.filter (p: lib.isDerivation p && !(builtins.elem (lib.getName p) declaredSystemNames)) definition.value))
  options.environment.systemPackages.definitionsWithLocations;
  systemExtras = brewExtras ++ systemPackages;
  systemIds = map (row: row.id) systemExtras;
  inventory =
    builtins.filter (row: row.selected || !(builtins.elem row.id systemIds)) home.providerTools.inventory
    ++ systemExtras;
  nixRows = builtins.filter (row: row.selected && row.provider == "nix") inventory;
  brewConflicts = lib.concatMap (row: let
    alternative = programLibrary.programCatalog.${row.id}.providers.homebrew or {};
    matches = kind: names:
      lib.unique (lib.intersectLists names (
        [row.id (row.packageName or row.identifier)]
        ++ lib.optional ((alternative.kind or null) == kind) alternative.identifier
      ));
    describe = option: name: "${row.id} from Nix (${row.owner}) and ${option} (${name})";
  in
    map (describe "homebrew.brews") (matches "formula" brew.brews)
    ++ map (describe "homebrew.casks") (matches "cask" brew.casks))
  nixRows;
in {
  imports = [(programLibrary.channelSystemModule target user)];
  options.providerTools.inventory = lib.mkOption {
    type = lib.types.listOf lib.types.attrs;
    readOnly = true;
  };
  config =
    {
      providerTools.inventory = inventory;
      assertions = [
        {
          assertion = lib.all (r: !(r.selected && r.provider != "nix" && lib.any (p: p.id == r.id) systemPackages)) home.providerTools.inventory;
          message = "providerTools: duplicate Nix/channel ownership across system and home";
        }
        {
          assertion = brewConflicts == [];
          message = "providerTools: duplicate Nix/Homebrew ownership: ${lib.concatStringsSep "; " brewConflicts}";
        }
      ];
    }
    // lib.optionalAttrs darwin {
      home-manager.users.${user}.providerDarwin.homebrew = brew;
    };
}
