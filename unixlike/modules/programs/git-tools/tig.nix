import ../../../api/define-program.nix {
  id = "tig";
  group = "git-tools";
  supply = {
    providers.nix = {
      identifier = "tig";
      packageOnly = true;
    };
  };
}
