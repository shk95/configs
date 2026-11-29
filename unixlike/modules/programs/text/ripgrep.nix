import ../../../api/define-program.nix {
  id = "ripgrep";
  group = "text";
  supply = {
    providers.nix = {
      identifier = "ripgrep";
      packageOnly = true;
    };
  };
}
