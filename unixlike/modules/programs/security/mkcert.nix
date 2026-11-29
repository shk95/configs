import ../../../api/define-program.nix {
  id = "mkcert";
  group = "security";
  supply = {
    providers.nix = {
      identifier = "mkcert";
      packageOnly = true;
    };
  };
}
