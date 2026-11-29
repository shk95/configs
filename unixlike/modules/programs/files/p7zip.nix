import ../../../api/define-program.nix {
  id = "p7zip";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "p7zip";
      packageOnly = true;
    };
  };
}
