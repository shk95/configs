import ../../../api/define-program.nix {
  id = "croc";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "croc";
      packageOnly = true;
    };
  };
}
