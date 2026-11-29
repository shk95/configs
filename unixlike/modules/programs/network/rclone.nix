import ../../../api/define-program.nix {
  id = "rclone";
  group = "network";
  supply = {
    providers.nix = {
      identifier = "rclone";
      packageOnly = true;
    };
  };
}
