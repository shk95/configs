# Select the native home and system modules for one host environment.
{
  lib,
  modules,
  systemInventory,
  wslModule,
}: let
  home = modules.homeManager;
  inherit (modules) nixos;
  stateVersions = import ./state-versions.nix;
in
  {
    target,
    user,
    git,
    graphical,
    wsl,
  }: let
    darwin = target == "darwin";
    nixosHost = target == "nixos";
  in {
    homeModules =
      [home.shared {home.stateVersion = stateVersions.home;}]
      ++ lib.optional nixosHost {
        providerTools.classes = lib.mkDefinition {
          file = toString ./default.nix;
          value = ["nixos"];
        };
      }
      ++ lib.optional darwin home.darwin
      ++ lib.optional wsl home.wsl
      ++ lib.optional graphical home.desktop
      ++ lib.optional (graphical && !darwin) home.linuxGraphical
      ++ lib.optional (target == "home") home.standalone
      ++ [{_module.args.environmentIdentity = {inherit user git;};}];
    systemModules = lib.optionals (target != "home") ([
        (
          if darwin
          then modules.darwin.environment
          else nixos.environment
        )
        {system.stateVersion = stateVersions.${target};}
        {_module.args.environmentIdentity = {inherit user;};}
        (systemInventory darwin user)
      ]
      ++ lib.optionals (nixosHost && wsl) [
        wslModule
        {
          wsl.enable = lib.mkDefault true;
          wsl.defaultUser = lib.mkDefault user;
        }
      ]
      ++ lib.optional (nixosHost && graphical && nixos ? graphical) nixos.graphical);
  }
