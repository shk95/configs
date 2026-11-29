import ../../../api/define-program.nix {
  id = "pavucontrol";
  group = "desktop-tools";
  supply = {
    requiredClasses = ["linuxGraphical"];
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "pavucontrol";
      packageOnly = true;
    };
  };
}
