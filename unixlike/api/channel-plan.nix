# Follow only the channels selected on this host. Keep preference selection separate.
{
  lib,
  catalog,
  channels,
  cfg,
  system,
  direct,
  available,
  config,
  pkgs,
  nativePackage,
  sourceFor,
}: let
  visit = path: state: name: let
    channel = channels.${name};
    step = "channel ${name}";
    trace = path ++ [step];
    fail = trail: reason: throw "program supply: ${lib.concatStringsSep " -> " trail}: ${reason}";
    require = acc: requirement: let
      inherit (requirement) program executable;
      trail = trace ++ ["program ${program}"];
      entry = catalog.${program} or (fail trail "unknown program");
      choice = cfg.programs.${program};
      sources = acc.requiredBy.${program} or [];
      next = acc // {requiredBy = acc.requiredBy // {${program} = lib.unique (sources ++ [name]);};};
    in
      assert builtins.elem executable (entry.executables or []) || fail trail "does not export ${executable}";
      assert !choice.explicitlyDisabled || fail trail "explicitly disabled";
      assert available program entry || fail trail "required host class is unavailable";
      assert builtins.elem system entry.providers.${choice.provider}.platforms || fail trail "supplier ${choice.provider} does not support ${system}";
        visit trail next choice.provider;
    settled = lib.foldl' require state (lib.attrValues channel.requires);
  in
    if name == "upstream"
    then state
    else if builtins.elem step path
    then fail trace "cyclic tool dependency"
    else if state.active ? ${name}
    then state
    else settled // {active = settled.active // {${name} = true;};};
  roots =
    lib.foldl' (state: id: visit ["program ${id}"] state cfg.programs.${id}.provider)
    {
      active = {};
      requiredBy = {};
    } (builtins.attrNames (lib.filterAttrs direct catalog));
  closure = lib.foldl' (visit []) roots (["nix"] ++ cfg.channels.extra);
  required = id: closure.requiredBy ? ${id};
  requested = id: entry: direct id entry || required id;
  activationName = name: "providerChannel-${name}";
  toolPaths = name:
    lib.mapAttrs (_: requirement: let
      inherit (requirement) program executable;
      entry = catalog.${program};
      provider = cfg.programs.${program}.provider;
      source = sourceFor program provider;
      supply = entry.providers.${provider};
      package =
        if provider == "nix"
        then nativePackage entry
        else null;
      path = source.executable ({
          inherit config pkgs lib package supply;
          id = program;
          name = executable;
        }
        // lib.optionalAttrs (source.requires != {}) {tools = toolPaths provider;});
    in
      assert source.executable != null || throw "${name} requires ${program}.${executable}: channel ${provider} cannot expose executables";
      assert (provider != "nix" || package != null) && source.applied {inherit config supply;} || throw "${name}: supplier ${provider} cannot supply ${program}.${executable}";
      assert builtins.isString path && lib.hasPrefix "/" path || throw "${name}: expected absolute path for ${program}.${executable}"; path)
    channels.${name}.requires;
  predecessors = name:
    lib.unique (lib.concatMap (r: let
      provider = cfg.programs.${r.program}.provider;
      source = sourceFor r.program provider;
    in
      lib.optional (source.activate != null) (activationName provider) ++ source.readyAfter {inherit config pkgs lib;}) (lib.attrValues channels.${name}.requires));
  requests = lib.mapAttrs (name: channel:
    lib.mapAttrsToList (id: entry: {
      inherit id;
      supply = entry.providers.${name};
      version =
        if cfg.programs.${id}.version == null
        then channel.defaultVersion
        else cfg.programs.${id}.version;
    }) (lib.filterAttrs (id: entry:
      entry.providers ? ${name} && cfg.programs.${id}.provider == name && requested id entry)
    catalog))
  channels;
in {
  inherit (closure) active requiredBy;
  inherit required requested requests activationName toolPaths predecessors;
}
