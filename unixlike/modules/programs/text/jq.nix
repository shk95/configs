import ../../../api/define-program.nix {
  id = "jq";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "jq";
      packageOnly = true;
    };
  };
}
