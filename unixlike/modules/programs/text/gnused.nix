import ../../../api/define-program.nix {
  id = "gnused";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "gnused";
      packageOnly = true;
    };
  };
}
