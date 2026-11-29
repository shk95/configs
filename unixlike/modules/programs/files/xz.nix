import ../../../api/define-program.nix {
  id = "xz";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "xz";
      packageOnly = true;
    };
  };
}
