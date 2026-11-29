import ../../../api/define-program.nix {
  id = "android-commandlinetools";
  group = "development";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "android-commandlinetools";
      kind = "cask";
    };
  };
}
