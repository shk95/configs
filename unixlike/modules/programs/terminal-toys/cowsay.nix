import ../../../api/define-program.nix {
  id = "cowsay";
  group = "terminal-toys";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "cowsay";
      kind = "formula";
    };
  };
}
