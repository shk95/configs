import ../../../api/define-program.nix {
  id = "font-hack-nerd-font";
  group = "fonts";
  supply = {
    platforms = ["aarch64-darwin"];
    kind = "font";
    providers.homebrew = {
      identifier = "font-hack-nerd-font";
      kind = "cask";
    };
  };
}
