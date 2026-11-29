import ../../../api/define-program.nix {
  id = "gping";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "gping";
      packageOnly = true;
    };
  };
}
