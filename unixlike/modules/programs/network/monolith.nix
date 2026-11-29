import ../../../api/define-program.nix {
  id = "monolith";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "monolith";
      packageOnly = true;
    };
  };
}
