import ../../../api/define-program.nix {
  id = "veracrypt-fuse-t";
  group = "security";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "veracrypt-fuse-t";
      kind = "cask";
    };
  };
}
