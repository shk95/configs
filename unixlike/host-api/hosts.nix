{
  nixpkgs,
  home-manager,
  nix-darwin,
  lib,
}: platform: {
  system,
  user,
  git,
  environment,
  homeDirectory,
  programs,
  groups,
  channels,
  supply,
  homeModules,
  systemModules,
  ...
}: let
  standalone = platform == "home";
  darwin = platform == "darwin";
  inherit (environment) wsl graphical;
  supplied = supply.programEnvironment {
    target = platform;
    inherit user git graphical wsl;
  };
  integration = name: settings: let
    value = supply.environmentIntegrations.${name} or (throw "Unknown environment integration ${name}");
  in
    if
      builtins.elem platform value.targets
      && (!value.graphical || graphical)
    then
      value.modules {
        inherit settings;
        target = platform;
      }
    else throw "${platform}: incompatible environment integration ${name}";
  selected = lib.mapAttrsToList integration environment.integrations;
  home =
    supplied.homeModules
    ++ [
      (import ./profile-programs.nix {inherit lib supply programs groups channels;})
    ]
    ++ lib.concatMap (p: p.homeModules) selected ++ homeModules;
  integratedHome = {
    config,
    options,
    ...
  }: let
    account = config.users.users.${user} or null;
    enabledWSL = options ? wsl.enable && config.wsl.enable;
  in {
    nixpkgs = supply.packageSettings;
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      users.${user}.imports =
        home
        ++ [
          {
            home.username = lib.mkDefault user;
            home.homeDirectory = lib.mkDefault (
              if account == null
              then
                (
                  if darwin
                  then "/Users/${user}"
                  else "/home/${user}"
                )
              else account.home
            );
          }
        ];
    };
    assertions =
      [
        {
          assertion = account != null && config.home-manager.users.${user}.home.homeDirectory == account.home;
          message = "${platform}: create the selected account and use its home directory.";
        }
      ]
      ++ lib.optionals (!darwin) [
        {
          assertion = wsl == enabledWSL;
          message = "mkNixos: wsl.enable must agree with environment.wsl.";
        }
      ];
  };
  systemArgs = {
    inherit system;
    modules =
      systemModules
      ++ [
        (
          if darwin
          then home-manager.darwinModules.home-manager
          else home-manager.nixosModules.home-manager
        )
      ]
      ++ supplied.systemModules ++ lib.concatMap (p: p.systemModules) selected ++ [integratedHome];
  };
in
  if
    !(builtins.elem system (
      if darwin
      then ["aarch64-darwin"]
      else if standalone
      then ["x86_64-linux"]
      else ["x86_64-linux" "aarch64-linux"]
    ))
  then throw "${platform}: unsupported system ${system}"
  else if wsl && (darwin || graphical)
  then throw "${platform}: incompatible WSL selection"
  else if standalone
  then
    if systemModules != [] || lib.any (p: p.systemModules != []) selected
    then throw "standalone Home cannot have systemModules"
    else if !builtins.isString homeDirectory || !(lib.hasPrefix "/" homeDirectory)
    then throw "mkHome: provide an absolute homeDirectory"
    else
      home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs (supply.packageSettings // {inherit system;});
        modules = home ++ [{home.homeDirectory = lib.mkDefault homeDirectory;}];
      }
  else if homeDirectory != null
  then throw "${platform}: the system account supplies homeDirectory"
  else if darwin
  then nix-darwin.lib.darwinSystem systemArgs
  else nixpkgs.lib.nixosSystem systemArgs
