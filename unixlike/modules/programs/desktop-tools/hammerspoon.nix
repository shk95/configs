import ../../../api/define-program.nix {
  id = "hammerspoon";
  group = "desktop-tools";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "hammerspoon";
      kind = "cask";
    };
  };
}
