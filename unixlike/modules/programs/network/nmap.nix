import ../../../api/define-program.nix {
  id = "nmap";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "nmap";
      packageOnly = true;
    };
  };
}
