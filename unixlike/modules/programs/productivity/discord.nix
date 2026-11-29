import ../../../api/define-program.nix {
  id = "discord";
  group = "productivity";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "discord";
      kind = "cask";
    };
  };
}
