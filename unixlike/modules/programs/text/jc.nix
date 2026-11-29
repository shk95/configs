import ../../../api/define-program.nix {
  id = "jc";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "jc";
      packageOnly = true;
    };
  };
}
