import ../../../api/define-program.nix {
  id = "nix-output-monitor";
  group = "system";
  supply = {
    providers.nix = {
      identifier = "nix-output-monitor";
      packageOnly = true;
    };
  };
}
