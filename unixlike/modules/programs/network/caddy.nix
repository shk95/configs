import ../../../api/define-program.nix {
  id = "caddy";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "caddy";
      packageOnly = true;
    };
  };
}
