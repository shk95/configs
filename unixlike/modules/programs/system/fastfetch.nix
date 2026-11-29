import ../../../api/define-program.nix {
  id = "fastfetch";
  group = "system";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.homebrew = {
      identifier = "fastfetch";
      kind = "formula";
    };
  };
}
