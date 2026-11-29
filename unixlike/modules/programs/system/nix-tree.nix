import ../../../api/define-program.nix {
  id = "nix-tree";
  group = "system";
  supply = {
    providers.nix = {
      identifier = "nix-tree";
      packageOnly = true;
    };
  };
}
