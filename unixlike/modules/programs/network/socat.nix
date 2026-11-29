import ../../../api/define-program.nix {
  id = "socat";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "socat";
      packageOnly = true;
    };
  };
}
