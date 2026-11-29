import ../../../api/define-program.nix {
  id = "remmina";
  group = "network";
  supply = {
    requiredClasses = ["linuxGraphical"];
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "remmina";
      packageOnly = true;
    };
  };
}
