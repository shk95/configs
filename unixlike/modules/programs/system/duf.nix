import ../../../api/define-program.nix {
  id = "duf";
  group = "system";
  supply = {
    providers.nix = {
      identifier = "duf";
      packageOnly = true;
    };
  };
}
