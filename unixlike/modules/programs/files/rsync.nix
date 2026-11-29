import ../../../api/define-program.nix {
  id = "rsync";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "rsync";
      packageOnly = true;
    };
  };
}
