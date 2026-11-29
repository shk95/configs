import ../../../api/define-program.nix {
  id = "maccy";
  group = "desktop-tools";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "maccy";
      kind = "cask";
    };
  };
}
