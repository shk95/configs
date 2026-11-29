import ../../../api/define-program.nix {
  id = "fd";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "fd";
      packageOnly = true;
    };
  };
}
