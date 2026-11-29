import ../../../api/define-program.nix {
  id = "ruff";
  group = "development";
  supply = {
    executables = ["ruff"];
    providers = {
      nix = {
        identifier = "ruff";
        packageOnly = true;
      };
      uv-tool.identifier = "ruff";
    };
  };
}
