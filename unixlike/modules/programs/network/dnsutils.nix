import ../../../api/define-program.nix {
  id = "dnsutils";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "dnsutils";
      packageOnly = true;
    };
  };
}
