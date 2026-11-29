import ../../../api/define-program.nix {
  id = "keyboardcleantool";
  group = "desktop-tools";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "keyboardcleantool";
      kind = "cask";
    };
  };
}
