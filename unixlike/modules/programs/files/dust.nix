import ../../../api/define-program.nix {
  id = "dust";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "dust";
      packageOnly = true;
    };
  };
}
