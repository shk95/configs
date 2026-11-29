import ../../../api/define-program.nix {
  id = "insomnia";
  group = "development";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "insomnia";
      kind = "cask";
    };
  };
}
