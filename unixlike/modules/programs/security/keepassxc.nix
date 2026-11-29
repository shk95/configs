import ../../../api/define-program.nix {
  id = "keepassxc";
  group = "security";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "keepassxc";
      kind = "cask";
    };
  };
}
