import ../../../api/define-program.nix {
  id = "claude";
  group = "agents";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "claude";
      kind = "cask";
    };
  };
}
