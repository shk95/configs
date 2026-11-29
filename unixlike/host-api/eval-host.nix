# Discover profile paths from the machine module graph, then type-check the
# complete graph against its extended catalog. Ordinary imports stay in the
# graph of their caller, including modules using mkMerge or mkIf.
{
  lib,
  hostOptions,
  pkgsFor,
}: {
  manifest,
  profileDirectory ? null,
  modules ? [],
  specialArgs ? {},
}: let
  profileOption.options.profiles = lib.mkOption {
    type = lib.types.listOf (lib.types.either lib.types.path (lib.types.strMatching "[a-zA-Z0-9_][a-zA-Z0-9_.-]*"));
    apply = map (profile:
      if !builtins.isString profile || lib.hasPrefix "/" profile
      then profile
      else if profileDirectory == null
      then throw "Named host profile '${profile}' requires a profileDirectory"
      else profileDirectory + "/${profile}.nix");
    default = [];
    description = "Host profile modules selected by this machine.";
  };
  fields = ["programs" "groups" "channels" "environment"];
  baseModules =
    [hostOptions profileOption manifest ({config, ...}: {_module.args.pkgs = pkgsFor config.system;})]
    ++ modules;
  # Discover paths from machine facts alone. Profiles may declare additional
  # options for machine values, so check those in the complete evaluation.
  discovery = lib.evalModules {
    inherit specialArgs;
    modules =
      baseModules
      ++ [
        {
          _module.check = false;
          system = lib.mkOptionDefault (throw "Declare system in the machine when using it to choose profiles");
        }
      ];
  };
  checkProfile = path: let
    entry =
      if builtins.pathExists (toString path + "/.")
      then path + "/default.nix"
      else path;
  in
    if builtins.pathExists entry
    then path
    else throw "Missing host profile: ${toString entry}";
  selected =
    builtins.addErrorContext
    "while choosing profiles from machine declarations (a selected profile cannot supply its own selection condition)"
    (map checkProfile discovery.config.profiles);
  complete = lib.evalModules {
    inherit specialArgs;
    modules = baseModules ++ selected;
  };
  # Check the machine graph with the effective config so conditional writes
  # from ordinary imports are checked even when a profile enables them.
  machine = lib.evalModules {
    specialArgs = specialArgs // {inherit (complete) config options;};
    modules = [
      manifest
      profileOption
      {
        freeformType = lib.types.lazyAttrsOf lib.types.raw;
        options = lib.genAttrs fields (_: lib.mkOption {});
      }
    ];
  };
  misplaced = lib.findFirst (name: machine.options.${name}.isDefined) null fields;
in {
  # Routing reads only the platform. Catalog validation belongs to the host
  # being built, even when another machine supplied its platform in a profile.
  selectionSources = root:
    import ./selection-sources.nix {
      inherit lib root;
      inherit (complete) options;
    };
  platform = complete.config.platform;
  routingPlatform = let
    final = builtins.tryEval complete.config.platform;
    routing =
      if final.success
      then final
      else builtins.tryEval discovery.config.platform;
  in
    if routing.success
    then routing.value
    else null;
  config =
    if misplaced != null
    then throw "${builtins.head machine.options.${misplaced}.files}: select '${misplaced}' in a host profile and list its path in profiles"
    else if complete.config.profiles != selected
    then throw "Selected profiles must be determined by machine declarations. Compose profiles through imports."
    else complete.config;
}
