import ../../../api/define-program.nix {
  id = "chatgpt";
  group = "agents";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "chatgpt";
      kind = "cask";
    };
  };
}
