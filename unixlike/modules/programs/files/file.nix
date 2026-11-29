import ../../../api/define-program.nix {
  id = "file";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "file";
      packageOnly = true;
    };
  };
}
