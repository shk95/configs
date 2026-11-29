import ../../../api/define-program.nix {
  id = "visual-studio-code";
  group = "development";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "visual-studio-code";
      kind = "cask";
    };
  };
}
