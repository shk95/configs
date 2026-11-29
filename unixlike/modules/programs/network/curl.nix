import ../../../api/define-program.nix {
  id = "curl";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "curl";
      packageOnly = true;
    };
  };
}
