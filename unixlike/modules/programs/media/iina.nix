import ../../../api/define-program.nix {
  id = "iina";
  group = "media";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "iina";
      kind = "cask";
    };
  };
}
