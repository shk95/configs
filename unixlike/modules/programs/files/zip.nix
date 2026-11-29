import ../../../api/define-program.nix {
  id = "zip";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "zip";
      packageOnly = true;
    };
  };
}
