# INV unixlike/tool-supply-ownership: resolve and apply the selected suppliers.
{
  lib,
  catalog,
  channels,
  sourceFor,
  installModules,
  installs,
}: let
  schema = import ./selection-options.nix {inherit lib;};
  classDefinition = name:
    lib.mkDefinition {
      file = toString ./program-supply.nix;
      value = [name];
    };
  groupNames = lib.unique (map (entry: entry.group) (lib.attrValues catalog));
in {
  homeManager = {
    shared = {
      config,
      lib,
      pkgs,
      options,
      osConfig ? null,
      ...
    }: let
      cfg = config.providerTools;
      system = pkgs.stdenv.hostPlatform.system;
      supported = entry: entry.defaultProviders ? ${system};
      hasClass = entry:
        entry.requiredClasses == [] || lib.any (name: builtins.elem name cfg.classes) entry.requiredClasses;
      available = id: entry:
        (entry.deployment != "system" || osConfig != null || cfg.programs.${id}.provider != "nix")
        && hasClass entry;
      nativeConfig = entry:
        if entry.deployment == "system"
        then osConfig
        else config;
      supplierSupported = entry: provider: builtins.elem system entry.providers.${provider}.platforms;
      packageFor = entry: lib.attrByPath (lib.splitString "." entry.providers.nix.identifier) null pkgs;
      direct = id: entry: let
        choice = cfg.programs.${id};
      in
        choice.enable
        && supported entry
        && available id entry
        && supplierSupported entry choice.provider;
      plan = import ./channel-plan.nix {inherit lib catalog channels cfg system direct available config pkgs nativePackage sourceFor;};
      inherit (plan) required requested requests activationName toolPaths predecessors;
      systemPackage = entry:
        if osConfig != null && entry.providers ? nix && entry.providers.nix ? systemPackage
        then lib.attrByPath entry.providers.nix.systemPackage null osConfig
        else null;
      nativePackage = entry: let
        fallback = packageFor entry;
        native = nativeConfig entry;
        base = lib.init entry.nativeEnable;
      in
        if systemPackage entry != null
        then systemPackage entry
        else if entry.nativeEnable == null || native == null
        then fallback
        else lib.attrByPath (base ++ ["finalPackage"]) (lib.attrByPath (base ++ ["package"]) fallback native) native;
      nativeEnabled = entry:
        entry.nativeEnable == null || lib.attrByPath entry.nativeEnable false (nativeConfig entry);
      # Determine placement from requests, independently of the inventory that
      # observes the merged package lists. A systemPackage belongs to its service.
      packagesFor = deployment:
        lib.concatLists (lib.mapAttrsToList (id: entry: let
          choice = cfg.programs.${id};
          packageOnly = entry.providers.nix.packageOnly or false;
          dependency = deployment == "home" && required id && !choice.enable && !(installs.${id}.nix ? home);
        in
          lib.optional (entry.deployment
            == deployment
            && choice.provider == "nix"
            && (packageOnly || dependency)
            && requested id entry
            && (required id || nativeEnabled entry)
            && systemPackage entry == null
            && nativePackage entry != null)
          (nativePackage entry))
        catalog);
      active = name: plan.active ? ${name};
      channelArgs = name:
        {
          inherit catalog config pkgs lib;
          requests = requests.${name};
        }
        // lib.optionalAttrs (channels.${name}.requires != {}) {tools = toolPaths name;};
      homeChannels = lib.mapAttrsToList (name: channel:
        lib.mkIf (builtins.elem system channel.platforms && active name) (lib.mkMerge [
          (
            if channel.home == null
            then {}
            else channel.home (channelArgs name)
          )
          (lib.optionalAttrs (channel.activate != null) (let
            script = channel.activate (channelArgs name);
          in {
            home.activation.${activationName name} =
              lib.mkIf (script != "")
              (lib.hm.dag.entryAfter (["writeBoundary" "linkGeneration"] ++ predecessors name) script);
          }))
        ])) (lib.filterAttrs (_: c: c.home != null || c.activate != null) channels);
      catalogInventory =
        lib.mapAttrs (id: entry: let
          choice = cfg.programs.${id};
          inherit (choice) provider;
          source = sourceFor id provider;
          supply = entry.providers.${provider} or {};
          package =
            if provider == "nix" && (entry.deployment != "system" || available id entry)
            then nativePackage entry
            else null;
          packagePathsForEntry =
            if entry.deployment == "system"
            then systemPackagePaths
            else homePackagePaths;
          nixApplied =
            if systemPackage entry != null
            then builtins.elem (toString package) systemPackagePaths
            else if required id
            then true
            else if entry.nativeEnable != null
            then nativeEnabled entry
            else builtins.elem (toString package) packagePathsForEntry;
        in {
          inherit id provider;
          requiredBy = plan.requiredBy.${id} or [];
          inherit (entry) kind owner group;
          selectionReason =
            if direct id entry
            then
              (
                if choice.explicitEnable
                then "program"
                else "group"
              )
            else if required id
            then "dependency"
            else null;
          deployment =
            if provider == "nix" && systemPackage entry != null
            then "system"
            else if source.deployment == null
            then entry.deployment
            else source.deployment;
          supported = supported entry && supplierSupported entry provider;
          available = available id entry;
          selected =
            requested id entry
            && (
              if provider == "nix"
              then package != null && nixApplied
              else source.applied {inherit config supply;}
            );
          identifier = supply.identifier or null;
          requestedVersion =
            if choice.version == null
            then source.defaultVersion
            else choice.version;
          packageName =
            if package == null
            then null
            else lib.getName package;
          lockedVersion =
            if package == null
            then null
            else package.version or null;
          installedVersion = null;
          source = "catalog";
        })
        catalog;
      rows = lib.attrValues catalogInventory;
      selectedRows = provider: builtins.filter (row: row.provider == provider && row.selected) rows;
      nixRows = selectedRows "nix";
      knownNames =
        map (r: r.packageName)
        (builtins.filter (r: r.deployment == "home") nixRows);
      extras = lib.concatMap (definition:
        map (package: {
          id = lib.getName package;
          kind = "program";
          deployment = "home";
          supported = true;
          selected = true;
          provider = "nix";
          identifier = lib.getName package;
          requestedVersion = null;
          lockedVersion = package.version or null;
          installedVersion = null;
          owner = definition.file;
          source = "native-home";
        }) (builtins.filter (p: lib.isDerivation p && !(builtins.elem (lib.getName p) knownNames)) definition.value))
      options.home.packages.definitionsWithLocations;
      nativeIds = map (row: row.id) extras;
      packagePaths = packages: map toString (builtins.filter lib.isDerivation packages);
      homePackagePaths = packagePaths config.home.packages;
      systemPackagePaths = packagePaths (
        if osConfig == null
        then []
        else osConfig.environment.systemPackages
      );
      nixNames = map lib.getName (builtins.filter lib.isDerivation config.home.packages);
    in {
      imports = [(import ./files {inherit catalog;})];
      options.providerTools = {
        groups = lib.genAttrs groupNames schema.group;
        # Collect requests at the same module level as preference effects so
        # independent imports retain their native merge order.
        preferenceRequests = lib.mkOption {
          type = lib.types.attrsOf (lib.types.listOf (lib.types.listOf lib.types.str));
          internal = true;
          default = {};
        };
        classes = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          internal = true;
          default = [];
        };
        programs = lib.mkOption {
          default = {};
          type = lib.types.attrsOf (lib.types.submodule ({
            name,
            config,
            options,
            ...
          }: let
            entry = catalog.${name} or (throw "providerTools.programs: unknown program ID ${name}");
          in {
            options =
              {
                files = (import ./program-choices.nix {inherit lib;}).fileChoices name entry.files;
                preferences = lib.mkOption {
                  type = lib.types.listOf lib.types.str;
                  readOnly = true;
                  default = lib.unique (lib.concatLists (cfg.preferenceRequests.${name} or []));
                };
                explicitEnable = lib.mkOption {
                  internal = true;
                  readOnly = true;
                  type = lib.types.bool;
                  default = options.enable.highestPrio < (lib.mkOptionDefault null).priority;
                };
                explicitlyDisabled = lib.mkOption {
                  internal = true;
                  readOnly = true;
                  type = lib.types.bool;
                  default = !config.enable && config.explicitEnable;
                };
                requested = lib.mkOption {
                  type = lib.types.bool;
                  readOnly = true;
                  internal = true;
                  default = requested name entry;
                };
                nixSelected = lib.mkOption {
                  type = lib.types.bool;
                  readOnly = true;
                  internal = true;
                  default = config.enable && config.provider == "nix";
                };
              }
              // schema.program {
                suppliers = builtins.attrNames entry.providers;
                enable = supported entry && available name entry && cfg.groups.${entry.group};
                provider = entry.defaultProviders.${system} or (builtins.head (builtins.attrNames entry.providers));
              };
          }));
        };
        systemPackages = lib.mkOption {
          type = lib.types.listOf lib.types.package;
          readOnly = true;
          internal = true;
        };
        catalogInventory = lib.mkOption {
          type = lib.types.lazyAttrsOf lib.types.attrs;
          internal = true;
          readOnly = true;
        };
        inventory = lib.mkOption {
          type = lib.types.listOf lib.types.attrs;
          readOnly = true;
        };
        channels = {
          extra = lib.mkOption {
            type = lib.types.listOf (lib.types.enum (builtins.attrNames channels));
            default = [];
          };
          tools = lib.mkOption {
            type = lib.types.lazyAttrsOf (lib.types.attrsOf lib.types.str);
            readOnly = true;
          };
          active = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            readOnly = true;
          };
          requests = lib.mkOption {
            type = lib.types.lazyAttrsOf (lib.types.listOf lib.types.attrs);
            readOnly = true;
          };
        };
      };
      config = lib.mkMerge ([
          {
            # Keep required executables reachable even for consumers without a Home activation script.
            home.extraDependencies = lib.concatMap (id: let
              entry = catalog.${id};
            in
              lib.optional (cfg.programs.${id}.provider == "nix" && nativePackage entry != null) (nativePackage entry)) (builtins.attrNames plan.requiredBy);
            home.packages = packagesFor "home";
            providerTools = {
              classes = classDefinition "shared";
              systemPackages = packagesFor "system";
              programs = lib.mkDefinition {
                file = toString ./program-supply.nix;
                value = lib.mapAttrs (_: _: {}) catalog;
              };
              inherit catalogInventory;
              inventory =
                builtins.filter (row: row.selected || !(builtins.elem row.id nativeIds)) rows
                ++ lib.unique extras;
              channels = {
                inherit requests;
                tools = lib.mapAttrs (name: _: toolPaths name) plan.active;
                active = builtins.filter active (builtins.attrNames channels);
              };
            };
            assertions =
              [
                {
                  assertion = lib.all (id: builtins.hasAttr id catalog) (builtins.attrNames cfg.programs);
                  message = "providerTools.programs: unknown program ID";
                }
              ]
              ++ map (name: {
                assertion = builtins.deepSeq (toolPaths name) true;
                message = "channel ${name} has invalid tools";
              }) (builtins.attrNames plan.active)
              ++ map (name: {
                assertion = builtins.elem system channels.${name}.platforms;
                message = "channel ${name} does not support ${system}";
              })
              cfg.channels.extra
              ++ lib.concatLists (lib.mapAttrsToList (id: entry: let
                  choice = cfg.programs.${id};
                  nixPackage =
                    if entry.providers ? nix
                    then packageFor entry
                    else null;
                  nixName =
                    if nixPackage == null
                    then id
                    else lib.getName nixPackage;
                in [
                  {
                    assertion = !choice.enable || supported entry;
                    message = "providerTools: unsupported platform for ${id}";
                  }
                  {
                    assertion = !choice.enable || available id entry;
                    message =
                      if hasClass entry
                      then "providerTools: ${id} requires a system deployment"
                      else "providerTools: ${id} requires a host class from ${lib.concatStringsSep ", " entry.requiredClasses}";
                  }
                  {
                    assertion = !(requested id entry) || choice.version == null || (sourceFor id choice.provider).defaultVersion != null;
                    message = "providerTools: channel ${choice.provider} does not accept a version for ${id}";
                  }
                  {
                    assertion = !(requested id entry && choice.provider != "nix" && builtins.elem nixName nixNames);
                    message = "providerTools: duplicate Nix/${choice.provider} ownership for ${id}";
                  }
                  {
                    assertion = !choice.enable || choice.provider != "nix" || !(entry.providers.nix.packageOnly or false) || packageFor entry != null;
                    message = "providerTools: Nix package for ${id} is missing";
                  }
                  {
                    assertion = !choice.enable || supplierSupported entry choice.provider;
                    message = "providerTools: unsupported supplier platform for ${id}";
                  }
                ])
                catalog);
          }
        ]
        ++ installModules "home" {
          inherit config osConfig pkgs lib;
          home = config;
        }
        ++ homeChannels);
    };
    desktop.providerTools.classes = classDefinition "desktop";
    linuxGraphical.providerTools.classes = classDefinition "linuxGraphical";
    darwin.providerTools.classes = classDefinition "darwin";
    wsl.providerTools.classes = classDefinition "wsl";
  };
}
