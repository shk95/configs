import ../../../api/define-program.nix {
  id = "keka";
  group = "files";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "keka";
      kind = "cask";
    };
  };
}
