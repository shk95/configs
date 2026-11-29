import ../../../api/define-program.nix {
  id = "freerdp";
  group = "network";
  supply = {
    requiredClasses = ["linuxGraphical"];
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "freerdp";
      packageOnly = true;
    };
  };
}
