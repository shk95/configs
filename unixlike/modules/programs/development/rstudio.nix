import ../../../api/define-program.nix {
  id = "rstudio";
  group = "development";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "rstudio";
      kind = "cask";
    };
  };
}
