import ../../../api/define-program.nix {
  id = "dbeaver-community";
  group = "development";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "dbeaver-community";
      kind = "cask";
    };
  };
}
