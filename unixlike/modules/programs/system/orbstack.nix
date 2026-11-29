import ../../../api/define-program.nix {
  id = "orbstack";
  group = "system";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "orbstack";
      kind = "cask";
    };
  };
}
