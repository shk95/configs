import ../../../api/define-program.nix {
  id = "zen";
  group = "browsers";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "zen";
      kind = "cask";
    };
  };
}
