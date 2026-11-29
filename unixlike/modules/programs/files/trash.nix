import ../../../api/define-program.nix {
  id = "trash";
  group = "files";
  supply = {
    platforms = ["aarch64-darwin"];
    providers.nix = {
      identifier = "darwin.trash";
      packageOnly = true;
    };
  };
  preferences.aliasRm.home.shellAliases.rm = "trash";
}
