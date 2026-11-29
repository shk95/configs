import ../../../api/define-program.nix {
  id = "R";
  group = "development";
  supply = {
    providers.nix = {
      identifier = "R";
      packageOnly = true;
    };
  };
}
