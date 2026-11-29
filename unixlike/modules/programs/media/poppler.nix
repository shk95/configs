import ../../../api/define-program.nix {
  id = "poppler";
  group = "media";
  supply = {
    providers.nix = {
      identifier = "poppler";
      packageOnly = true;
    };
  };
}
