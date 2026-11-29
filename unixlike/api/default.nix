# Standalone entry point. Only the application chooses which files to load.
{
  lib,
  inputs ? {},
  sourceRoot ? null,
}: let
  defineProgram = import ./define-program.nix;
  defineChannel = import ./channels/define.nix;
  upstream = defineChannel {inherit (import ./supply-schema.nix) platforms;};
  load = value: let
    fromFile = builtins.isPath value || builtins.isString value;
    program = defineProgram (
      if fromFile
      then import value
      else value
    );
    file =
      if fromFile
      then toString value
      else "consumer program ${program.id}";
    owner =
      if sourceRoot == null
      then file
      else lib.removePrefix (toString sourceRoot + "/") file;
  in {inherit program file owner;};

  resolve = channels: {
    program,
    owner,
    ...
  }: let
    inherit (program) supply;
    schema = import ./supply-schema.nix;
    platforms = supply.platforms or schema.platforms;
    providers = lib.mapAttrs (name: supplier: let
      channel =
        if name == "upstream"
        then upstream
        else channels.${name} or (throw "program ${program.id}: unknown channel ${name}");
    in
      assert channel.validate supplier || throw "program ${program.id}: invalid ${name} supply";
        builtins.removeAttrs supplier ["install"]
        // {
          platforms = builtins.filter (system: builtins.elem system (supplier.platforms or platforms) && builtins.elem system channel.platforms) platforms;
        })
    supply.providers;
    defaultFor = system: let
      candidates = builtins.attrNames (lib.filterAttrs (_: provider: builtins.elem system provider.platforms) providers);
      declared = (supply.defaults or {}).${schema.platformFamily system} or null;
    in
      if candidates == []
      then null
      else if declared != null
      then
        if builtins.elem declared candidates
        then declared
        else throw "program ${program.id}: default supplier ${declared} does not support ${system}"
      else if builtins.elem "nix" candidates
      then "nix"
      else if builtins.length candidates == 1
      then builtins.head candidates
      else throw "program ${program.id}: declare a default supplier for ${system} from ${lib.concatStringsSep ", " candidates}";
  in
    {
      kind = "program";
      nativeEnable = null;
      requiredClasses = [];
      deployment = "home";
      defaults = {};
    }
    // supply
    // {
      inherit owner platforms providers;
      channels = builtins.attrNames program.channels;
      inherit (program) group preferences files;
      defaultProviders = lib.filterAttrs (_: name: name != null) (lib.genAttrs platforms defaultFor);
    };

  assemble = entries: extensions: let
    byId = builtins.groupBy (entry: entry.program.id) entries;
    duplicates = lib.filterAttrs (_: definitions: builtins.length definitions > 1) byId;
    duplicate = builtins.head (builtins.attrNames duplicates);
    base = lib.mapAttrs (_: builtins.head) byId;
    extendEntry = id: entry: let
      extension = extensions.${id} or {};
      add = field: let
        original =
          if builtins.elem field ["providers" "defaults"]
          then entry.program.supply.${field} or {}
          else entry.program.${field};
        extra = extension.${field} or {};
        conflicts = builtins.attrNames (builtins.intersectAttrs original extra);
      in
        if conflicts == []
        then original // extra
        else throw "program ${id}: already defined ${field}.${builtins.head conflicts}";
    in
      assert builtins.removeAttrs extension ["files" "preferences" "providers" "defaults" "executables" "channels"] == {} || throw "program ${id}: extensions accept files, preferences, providers, defaults, executables and channels";
        entry
        // {
          program = defineProgram (entry.program
            // {
              supply =
                entry.program.supply
                // {
                  providers = add "providers";
                  defaults = add "defaults";
                }
                // lib.optionalAttrs (extension ? executables) {
                  executables = (entry.program.supply.executables or []) ++ extension.executables;
                };
              channels = add "channels";
              files = add "files";
              preferences = add "preferences";
            });
        };
    unique = base // lib.mapAttrs (id: _: extendEntry id base.${id}) extensions;
    channels = import ./channels/registry.nix {
      inherit lib defineChannel;
      programs = lib.mapAttrs (_: entry: entry.program) unique;
    };
    catalog = lib.mapAttrs (_: resolve channels) unique;
    installs = lib.mapAttrs (_: entry: lib.mapAttrs (_: p: p.install or {}) entry.program.supply.providers) unique;
    sourceFor = id: name:
      if name == "upstream"
      then
        upstream
        // builtins.intersectAttrs {
          executable = null;
          readyAfter = null;
        }
        installs.${id}.upstream
      else channels.${name};
    installModules = import ./program-installation.nix {inherit lib catalog installs;};
    fragments = map (entry: {
      _file = entry.file;
      modules =
        if builtins.isFunction entry.program.modules
        then entry.program.modules {inherit inputs;}
        else entry.program.modules;
    }) (builtins.attrValues unique);
    supplyModules = import ./program-supply.nix {inherit lib catalog channels sourceFor installModules installs;};
  in
    assert builtins.all (id: builtins.hasAttr id base || throw "Unknown program extension ${id}") (builtins.attrNames extensions);
    assert builtins.all (id: builtins.seq unique.${id}.program true) (builtins.attrNames extensions);
    assert lib.all (channel: builtins.seq channel true) (lib.attrValues channels);
    assert duplicates == {} || throw "programCatalog: duplicate definition for ${duplicate} in ${lib.concatMapStringsSep ", " (entry: entry.owner) duplicates.${duplicate}}";
    assert lib.all (entry: builtins.deepSeq entry.defaultProviders true && lib.all (supplier: builtins.seq supplier true) (lib.attrValues entry.providers)) (lib.attrValues catalog); {
      inherit defineProgram channels;
      channelSystemModule = import ./channels/system.nix {inherit channels installModules;};
      programCatalog = catalog;
      programs = lib.mapAttrs (_: entry: entry.program) unique;
      extend = {
        programs ? [],
        extensions ? {},
      }:
        assemble (builtins.attrValues unique ++ map load programs) extensions;
      selectPrograms = import ./select-programs.nix {inherit lib catalog;};
      contract.programSelection = import ./program-contract.nix {inherit lib catalog channels;};
      # The full provider merges these same fragments with its platform modules.
      inherit fragments supplyModules;
      modules =
        (lib.evalModules {
          modules = [(import ./module-classes.nix {}) {modules = supplyModules;}] ++ fragments;
        }).config.modules;
    };
in {
  inherit defineProgram defineChannel;
  mkProgramCatalog = definitions: assemble (map load definitions) {};
}
