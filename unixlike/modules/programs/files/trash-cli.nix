import ../../../api/define-program.nix {
  id = "trash-cli";
  group = "files";
  supply = {
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "trash-cli";
      packageOnly = true;
    };
  };
}
