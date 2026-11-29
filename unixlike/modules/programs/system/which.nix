import ../../../api/define-program.nix {
  id = "which";
  group = "system";
  supply = {
    providers.nix = {
      identifier = "which";
      packageOnly = true;
    };
  };
}
