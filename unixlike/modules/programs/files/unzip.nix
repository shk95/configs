import ../../../api/define-program.nix {
  id = "unzip";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "unzip";
      packageOnly = true;
    };
  };
}
