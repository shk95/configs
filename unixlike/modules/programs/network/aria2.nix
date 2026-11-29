import ../../../api/define-program.nix {
  id = "aria2";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "aria2";
      packageOnly = true;
    };
  };
}
