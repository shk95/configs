import ../../../api/define-program.nix {
  id = "gitflow";
  group = "git-tools";
  supply = {
    providers.nix = {
      identifier = "gitflow";
      packageOnly = true;
    };
  };
}
