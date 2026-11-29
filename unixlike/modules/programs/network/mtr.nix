import ../../../api/define-program.nix {
  id = "mtr";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "mtr";
      packageOnly = true;
    };
  };
}
