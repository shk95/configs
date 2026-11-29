# Private program regression fixtures. Each selects the native evaluator and
# the groups and integrations exercised by the provider tests.
{provider}: let
  inherit (provider) inputs;
  supply = provider.lib;
  fixture = target: args: let
    system =
      args.system or (
        if target == "darwin"
        then "aarch64-darwin"
        else "x86_64-linux"
      );
    wsl = args.environment.wsl or false;
    graphical = args.environment.graphical or (target != "nixos" && !wsl);
    user = "example";
    env = supply.programEnvironment {
      inherit target wsl graphical user;
      git = {
        name = "Example";
        email = "example@example.invalid";
      };
    };
    # Fixture defaults leave individual programs and groups overridable by probes.
    groups = [
      "agents"
      "browsers"
      "desktop-tools"
      "development"
      "files"
      "git-tools"
      "media"
      "network"
      "productivity"
      "security"
      "shell"
      "system"
      "terminal-emulators"
      "terminal-multiplexers"
      "terminal-toys"
      "text"
    ];
    niri = supply.environmentIntegrations.niriSession;
    session = niri.modules {
      inherit target;
      settings = (inputs.nixpkgs.lib.evalModules {modules = [{inherit (niri) options;}];}).config;
    };
    terminals = supply.environmentIntegrations.ghosttyFirst.modules {
      inherit target;
      settings = {};
    };
    home =
      env.homeModules
      ++ [
        ({lib, ...}: {
          providerTools = {
            groups = lib.genAttrs groups (_: lib.mkDefault true);
            programs = {
              ruff.enable = lib.mkDefault false;
              mise.enable = lib.mkIf (target == "darwin") (lib.mkDefault false);
            };
          };
        })
      ]
      ++ inputs.nixpkgs.lib.optionals (graphical && target != "darwin")
      (session.homeModules ++ terminals.homeModules)
      ++ (args.homeModules or []);
    integrated = {
      nixpkgs = supply.packageSettings;
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        users.example.imports = home;
      };
    };
    systemModules = env.systemModules ++ [integrated] ++ (args.systemModules or []);
  in
    if target == "home"
    then
      inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs (supply.packageSettings // {inherit system;});
        modules =
          home
          ++ [
            {
              home = {
                username = user;
                homeDirectory = "/home/" + user;
              };
            }
          ];
      }
    else if target == "darwin"
    then
      inputs.nix-darwin.lib.darwinSystem {
        inherit system;
        modules =
          systemModules
          ++ [
            inputs.home-manager.darwinModules.home-manager
            {
              system.primaryUser = user;
              users.users.example.home = "/Users/" + user;
              homebrew.enable = true;
            }
          ];
      }
    else
      inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        modules =
          systemModules
          ++ [
            inputs.home-manager.nixosModules.home-manager
            {
              users.users.example.isNormalUser = true;
              boot.loader.grub.enable = false;
              fileSystems."/" = {
                device = "/dev/disk/by-label/fixture";
                fsType = "ext4";
              };
            }
          ]
          ++ inputs.nixpkgs.lib.optionals graphical session.systemModules;
      };
in {
  home = fixture "home";
  linux = fixture "nixos";
  mac = fixture "darwin";
}
