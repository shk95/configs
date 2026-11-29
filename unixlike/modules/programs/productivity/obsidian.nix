import ../../../api/define-program.nix {
  id = "obsidian";
  group = "productivity";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "obsidian";
      kind = "cask";
    };
  };
}
