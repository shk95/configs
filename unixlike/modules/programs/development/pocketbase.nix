import ../../../api/define-program.nix {
  id = "pocketbase";
  group = "development";
  supply = {
    providers.nix = {
      identifier = "pocketbase";
      packageOnly = true;
    };
  };
}
