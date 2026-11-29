import ../../../api/define-program.nix {
  id = "wl-clipboard";
  group = "desktop-tools";
  supply = {
    requiredClasses = ["linuxGraphical"];
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "wl-clipboard";
      packageOnly = true;
    };
  };
}
