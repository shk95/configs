import ../../../api/define-program.nix {
  id = "procs";
  group = "system";
  supply = {
    providers.nix = {
      identifier = "procs";
      packageOnly = true;
    };
  };
}
