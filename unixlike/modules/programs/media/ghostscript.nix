import ../../../api/define-program.nix {
  id = "ghostscript";
  group = "media";
  supply = {
    providers.nix = {
      identifier = "ghostscript";
      packageOnly = true;
    };
  };
}
