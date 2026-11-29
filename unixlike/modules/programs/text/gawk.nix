import ../../../api/define-program.nix {
  id = "gawk";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "gawk";
      packageOnly = true;
    };
  };
}
