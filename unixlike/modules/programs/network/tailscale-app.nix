import ../../../api/define-program.nix {
  id = "tailscale-app";
  group = "network";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "tailscale-app";
      kind = "cask";
    };
  };
}
