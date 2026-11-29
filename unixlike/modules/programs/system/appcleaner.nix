import ../../../api/define-program.nix {
  id = "appcleaner";
  group = "system";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "appcleaner";
      kind = "cask";
    };
  };
}
