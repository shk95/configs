import ../../../api/define-program.nix {
  id = "bettercap";
  group = "network";
  supply = {
    defaults = {
      linux = "nix";
      darwin = "homebrew";
    };
    providers = {
      nix = {
        identifier = "bettercap";
        packageOnly = true;
        platforms = ["x86_64-linux" "aarch64-linux"];
      };
      homebrew = {
        platforms = ["aarch64-darwin"];
        identifier = "bettercap";
        kind = "formula";
      };
    };
  };
}
