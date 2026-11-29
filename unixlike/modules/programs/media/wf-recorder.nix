import ../../../api/define-program.nix {
  id = "wf-recorder";
  group = "media";
  supply = {
    requiredClasses = ["linuxGraphical"];
    platforms = ["x86_64-linux" "aarch64-linux"];
    providers.nix = {
      identifier = "wf-recorder";
      packageOnly = true;
    };
  };
}
