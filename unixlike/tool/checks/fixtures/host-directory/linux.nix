{
  platform = "nixos";
  programs.git.preferences = ["linearHistory"];
  groups = {
    agents = true;
    examples = true;
    system = true;
  };
  user = "example";
  git = {
    name = "Example";
    email = "example@example.invalid";
  };
  systemModules = [./linux-system.nix];
}
