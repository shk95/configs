import ../../../api/define-program.nix {
  id = "wget";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "wget";
      packageOnly = true;
    };
  };
}
