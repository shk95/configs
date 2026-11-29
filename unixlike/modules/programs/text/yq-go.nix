import ../../../api/define-program.nix {
  id = "yq-go";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "yq-go";
      packageOnly = true;
    };
  };
}
