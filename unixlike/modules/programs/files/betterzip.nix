import ../../../api/define-program.nix {
  id = "betterzip";
  group = "files";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "betterzip";
      kind = "cask";
    };
  };
}
