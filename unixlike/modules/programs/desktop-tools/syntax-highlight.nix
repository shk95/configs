import ../../../api/define-program.nix {
  id = "syntax-highlight";
  group = "desktop-tools";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "syntax-highlight";
      kind = "cask";
    };
  };
}
