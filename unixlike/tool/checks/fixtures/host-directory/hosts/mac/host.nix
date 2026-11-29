{
  platform = "darwin";
  system = "aarch64-darwin";
  user = "example";
  profiles = [../../brew-channel.nix];
  git = {
    name = "Example";
    email = "example@example.invalid";
  };
}
