import ../../../api/define-program.nix {
  id = "bitwarden-cli";
  group = "security";
  supply = {
    providers.nix = {
      identifier = "bitwarden-cli";
      packageOnly = true;
    };
  };
}
