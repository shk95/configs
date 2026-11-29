{
  programSupply,
  flake-parts,
  nixpkgs,
  home-manager,
  nix-darwin,
}: let
  inherit (nixpkgs) lib;
  hostOptions = import ./host-options.nix programSupply;
  evalHost = import ./eval-host.nix {inherit lib hostOptions pkgsFor;};
  platforms = {
    nixos = "mkNixos";
    darwin = "mkDarwin";
    home = "mkHome";
  };
  compose = import ./hosts.nix {inherit nixpkgs home-manager nix-darwin lib;};
  pkgsFor = system: import nixpkgs (programSupply.packageSettings // {inherit system;});
  declarations = import ./declarations.nix {inherit compose platforms evalHost;};
in {
  mkHostFlake = {inputs, ...} @ args:
    flake-parts.lib.mkFlake {inherit inputs;} {
      imports = [declarations (builtins.removeAttrs args ["inputs"])];
      systems = lib.mkDefault (import ../api/supply-schema.nix).platforms;
      perSystem = {
        system,
        pkgs,
        ...
      }: {
        _module.args.pkgs = lib.mkDefault (pkgsFor system);
        apps.host-settings = {
          type = "app";
          program = toString (pkgs.writeShellScript "host-settings" ''
            exec ${pkgs.python3}/bin/python3 ${./host-settings.py} "$@"
          '');
          meta.description = "Browse and explain host profile selections";
        };
      };
    };
  hosts = lib.mapAttrs' (platform: constructor:
    lib.nameValuePair constructor (args:
      compose platform
      (evalHost {
        profileDirectory = args.profileDirectory or null;
        manifest = {config = removeAttrs args ["profileDirectory"];};
      }).config))
  platforms;
}
