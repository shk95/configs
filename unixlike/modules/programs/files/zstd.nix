import ../../../api/define-program.nix {
  id = "zstd";
  group = "files";
  supply = {
    providers.nix = {
      identifier = "zstd";
      packageOnly = true;
    };
  };
}
