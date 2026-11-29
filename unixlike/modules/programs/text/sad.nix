import ../../../api/define-program.nix {
  id = "sad";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "sad";
      packageOnly = true;
    };
  };
}
