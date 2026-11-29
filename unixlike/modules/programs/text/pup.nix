import ../../../api/define-program.nix {
  id = "pup";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "pup";
      packageOnly = true;
    };
  };
}
