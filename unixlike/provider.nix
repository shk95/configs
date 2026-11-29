# Assemble the built-in catalog, the environment modules and their flake outputs.
{inputs}: let
  inherit (inputs.nixpkgs) lib;
  api = import ./api {
    inherit lib inputs;
    sourceRoot = inputs.self;
  };
  tree = inputs.import-tree.withLib lib;
  sources = {
    programs = tree.leaves ./modules/programs;
    environments = lib.concatMap (dir: tree.leaves dir) [
      ./modules/environments/shared
      ./modules/environments/targets
      ./modules/environments/contexts
      ./modules/environments/integrations
    ];
  };
  compose = {
    programs,
    environments,
  }: let
    build = programLibrary: integrationModules:
      inputs.flake-parts.lib.mkFlake {inherit inputs;} ({config, ...}: {
        imports =
          [
            ./provider/module-classes.nix
            ./provider/nixpkgs.nix
            ./provider/systems.nix
            ./provider/package-ownership.nix
            ./tool/outputs.nix
            ./tool/dev-shell.nix
            ./tool/checks/flake/generated-config.nix
            ./tool/checks/flake/programs.nix
          ]
          ++ environments ++ integrationModules ++ programLibrary.fragments;
        options.environmentIntegrations = import ./api/environment-integrations.nix {inherit lib;};
        config = {
          modules = programLibrary.supplyModules;
          flake.lib = {
            inherit (config) environmentIntegrations;
            programEnvironment = import ./modules/environments {
              inherit lib;
              inherit (config) modules;
              wslModule = inputs.nixos-wsl.nixosModules.default;
              systemInventory = import ./provider/system-inventory.nix {inherit programLibrary;};
            };
            inherit (api) defineProgram mkProgramCatalog;
            inherit (programLibrary) channels programs programCatalog selectPrograms contract;
            packageSettings = {
              config = config.nixpkgsConfig;
              overlays = builtins.attrValues config.nixpkgsOverlays;
            };
            extend = {
              programs ? [],
              extensions ? {},
              integrations ? {},
            }:
              (build (programLibrary.extend {inherit programs extensions;})
                (integrationModules ++ [{environmentIntegrations = integrations;}])).lib;
          };
        };
      });
  in
    build (api.mkProgramCatalog programs) [];
in {
  inherit compose sources;
}
