import ../../../api/define-program.nix {
  id = "python3";
  group = "development";
  supply = {
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "python3";
      packageOnly = true;
    };
  };
}
