import ../../../api/define-program.nix {
  id = "gnupg";
  group = "security";
  supply = {
    providers.nix = {
      identifier = "gnupg";
      packageOnly = true;
    };
  };
}
