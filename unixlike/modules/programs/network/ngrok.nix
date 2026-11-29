import ../../../api/define-program.nix {
  id = "ngrok";
  group = "network";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "ngrok";
      kind = "cask";
    };
  };
}
