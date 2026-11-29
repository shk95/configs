import ../../../api/define-program.nix {
  id = "gnutar";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "gnutar";
      packageOnly = true;
    };
  };
}
