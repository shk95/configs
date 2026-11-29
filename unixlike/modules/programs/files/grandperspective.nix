import ../../../api/define-program.nix {
  id = "grandperspective";
  group = "files";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "grandperspective";
      kind = "cask";
    };
  };
}
