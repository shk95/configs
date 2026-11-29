{pkgs, ...}: {
  systemModules = [{environment.variables.MANIFEST_SYSTEM = pkgs.stdenv.hostPlatform.system;}];
  extraPrograms = [
    {
      id = "example-formula";
      group = "examples";
      supply = {
        providers.homebrew = {
          identifier = "hello";
          kind = "formula";
        };
      };
    }
  ];

  profiles = [../../linux.nix];
  system = "aarch64-linux";
}
