import ../../../api/define-program.nix {
  id = "just";
  group = "development";
  supply = {
    providers.nix = {
      identifier = "just";
      packageOnly = true;
    };
  };
}
