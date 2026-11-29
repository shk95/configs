import ../../../api/define-program.nix {
  id = "pstree";
  group = "system";
  supply = {
    providers.nix = {
      identifier = "pstree";
      packageOnly = true;
    };
  };
}
