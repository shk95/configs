import ../../../api/define-program.nix {
  id = "cmatrix";
  group = "terminal-toys";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "cmatrix";
      kind = "formula";
    };
  };
}
