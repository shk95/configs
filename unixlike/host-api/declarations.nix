{
  compose,
  platforms,
  evalHost,
}: {
  lib,
  config,
  inputs,
  ...
}: let
  inherit (lib) filterAttrs mapAttrs mkOption types;
  directory = config.hostDirectory;
  load = name: _: let
    dir = directory + "/${name}";
    files = builtins.readDir dir;
    entry = file:
      if files.${file} or null == "regular"
      then dir + "/${file}"
      else throw "Host ${name} requires a regular ${file}";
    native = file: lib.optional (files ? ${file}) (entry file);
    evaluation = evalHost {
      inherit (config) profileDirectory;
      manifest = entry "host.nix";
      specialArgs = {
        inherit inputs;
        hostName = name;
      };
      modules = [
        {options.platform = mkOption {type = types.enum (builtins.attrNames platforms);};}
      ];
    };
    host = evaluation.config;
    identity = {
      inherit name;
      inherit (host) user;
    };
    attach = modules: file: let
      all = modules ++ native file;
    in
      lib.optional (all != []) {_module.args.host = identity;} ++ all;
    args =
      host
      // {
        systemModules = attach host.systemModules "system.nix";
        homeModules = attach host.homeModules "home.nix";
      };
    checked = assert host.platform != "home" || args.systemModules == [] || throw "Standalone home ${name} cannot declare system modules";
      builtins.seq host.supply.programCatalog (builtins.deepSeq [host.groups host.programs] args);
  in {
    args = checked;
    selectionSources = builtins.seq checked (evaluation.selectionSources inputs.self.outPath);
    inherit (evaluation) platform routingPlatform;
    output = compose host.platform (checked
      // {
        homeModules = checked.homeModules ++ [{providerTools.captureRoot = inputs.self.outPath;}];
      });
    catalog =
      host.supply.contract.programSelection
      // {
        integrations =
          mapAttrs (_: integration: {
            inherit (integration) targets graphical;
            settings =
              lib.mapAttrsRecursiveCond (value: !(lib.isOption value))
              (_: option: option.type.name)
              integration.options;
          })
          host.supply.environmentIntegrations;
      };
  };
  isHost = name: kind:
    if kind == "symlink" || (kind == "regular" && lib.hasSuffix ".nix" name)
    then throw "hostDirectory entry ${name} must be a host directory"
    else kind == "directory";
  hosts = mapAttrs load (filterAttrs isHost (builtins.readDir directory));
  outputs = platform:
    mapAttrs (_: host: host.output)
    # Keep an unclassifiable declaration as a lazy error. Fleet validation
    # must still fail, while looking up another host only forces its own output.
    (filterAttrs (_: host: host.routingPlatform == null || host.routingPlatform == platform) hosts);
in {
  options = {
    hostDirectory = mkOption {
      type = types.path;
      description = "Directory containing one host.nix manifest per host subdirectory.";
    };
    profileDirectory = mkOption {
      type = types.path;
      default = inputs.self.outPath + "/shared/profiles";
      description = "Directory containing named host profiles as <name>.nix files.";
    };
    flake.lib = mkOption {
      type = types.lazyAttrsOf types.raw;
      default = {};
    };
  };
  config.flake = {
    nixosConfigurations = outputs "nixos";
    darwinConfigurations = outputs "darwin";
    homeConfigurations = outputs "home";
    lib = {
      hostSelectionSources = mapAttrs (_: host: host.selectionSources) hosts;
      hostCatalogs = mapAttrs (_: host: host.catalog) hosts;
      hostSettings = mapAttrs (_: host: let
        standalone = host.platform == "home";
        system = host.output.config;
        home =
          if standalone
          then system
          else system.home-manager.users.${host.args.user};
      in
        import ./settings-report.nix {
          inherit lib home;
          catalog = host.catalog.programs;
          root = inputs.self.outPath;
          inventory = system.providerTools.inventory;
          inherit (host.args) environment;
        })
      hosts;
      hostDeclarations = mapAttrs (_: host:
        builtins.seq host.args {
          constructor = platforms.${host.platform};
          inherit (host.args) system user homeDirectory environment;
          systemModules = host.args.systemModules != [];
          homeModules = host.args.homeModules != [];
        })
      hosts;
    };
  };
}
