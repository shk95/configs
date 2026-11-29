import ../../../api/define-program.nix {
  id = "brave-browser";
  group = "browsers";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "brave-browser";
      kind = "cask";
    };
  };
}
