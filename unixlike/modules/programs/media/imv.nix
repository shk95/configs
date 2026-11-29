import ../../../api/define-program.nix {
  id = "imv";
  group = "media";
  supply = {
    requiredClasses = ["linuxGraphical"];
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "imv";
      packageOnly = true;
    };
  };
}
