{
  description = "Dendritic configuration for Unix-like hosts";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # INV unixlike/import-order-independence
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    paneru = {
      url = "github:karinushka/paneru";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Keep the public program API accessible even without the application tree.
  outputs = inputs: let
    api = import ./api {
      inherit inputs;
      inherit (inputs.nixpkgs) lib;
    };
    provider = import ./provider.nix {inherit inputs;};
    application = provider.compose provider.sources;
    hostApi = import ./host-api {
      programSupply = application.lib;
      inherit (inputs) flake-parts nixpkgs home-manager nix-darwin;
    };
  in {
    inherit
      (application)
      apps
      checks
      devShells
      formatter
      packages
      ;
    lib =
      api
      // {
        inherit (hostApi) hosts mkHostFlake;
        inherit
          (application.lib)
          channels
          contract
          environmentIntegrations
          packageSettings
          programCatalog
          programEnvironment
          programs
          selectPrograms
          extend
          ;
      };
  };
}
