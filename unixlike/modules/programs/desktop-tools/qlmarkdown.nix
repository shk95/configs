import ../../../api/define-program.nix {
  id = "qlmarkdown";
  group = "desktop-tools";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "qlmarkdown";
      kind = "cask";
    };
  };
}
