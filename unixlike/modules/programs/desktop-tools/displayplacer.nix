import ../../../api/define-program.nix {
  id = "displayplacer";
  group = "desktop-tools";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "displayplacer";
      kind = "formula";
    };
  };
}
