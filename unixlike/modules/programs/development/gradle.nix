import ../../../api/define-program.nix {
  id = "gradle";
  group = "development";
  supply = {
    providers.nix = {
      identifier = "gradle";
      packageOnly = true;
    };
  };
}
