import ../../../api/define-program.nix {
  id = "wireshark-app";
  group = "network";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "wireshark-app";
      kind = "cask";
    };
  };
}
