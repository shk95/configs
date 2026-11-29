import ../../../api/define-program.nix {
  id = "tree";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "tree";
      packageOnly = true;
    };
  };
}
