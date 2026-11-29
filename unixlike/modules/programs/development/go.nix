import ../../../api/define-program.nix {
  id = "go";
  group = "development";
  supply = {
    providers.nix = {
      identifier = "go";
      packageOnly = true;
    };
  };
}
