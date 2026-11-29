import ../../../api/define-program.nix {
  id = "cryptomator";
  group = "security";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "cryptomator";
      kind = "cask";
    };
  };
}
