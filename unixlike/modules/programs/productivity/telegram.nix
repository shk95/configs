import ../../../api/define-program.nix {
  id = "telegram";
  group = "productivity";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "telegram";
      kind = "cask";
    };
  };
}
