import ../../../api/define-program.nix {
  id = "hyperfine";
  group = "system";
  supply = {
    providers.nix = {
      identifier = "hyperfine";
      packageOnly = true;
    };
  };
}
