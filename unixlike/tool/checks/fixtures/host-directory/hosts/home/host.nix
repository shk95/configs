{
  profiles = [../../home-tools.nix ../../wsl.nix];
  platform = "home";
  system = "x86_64-linux";
  user = "example";
  extraPrograms = [
    {
      id = "semver";
      group = "examples";
      supply = {
        providers.npm-global.identifier = "semver";
      };
    }
  ];
  git = {
    name = "Example";
    email = "example@example.invalid";
  };
  homeDirectory = "/srv/example";
}
