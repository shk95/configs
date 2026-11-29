import ../../../api/define-program.nix {
  id = "android-platform-tools";
  group = "development";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "android-platform-tools";
      kind = "cask";
    };
  };
}
