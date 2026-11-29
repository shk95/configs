import ../../../api/define-program.nix {
  id = "doggo";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "doggo";
      packageOnly = true;
    };
  };
}
