# The repository hooks use this CLI for secret scanning.
import ../../../api/define-program.nix {
  id = "gitleaks";
  group = "security";
  supply = {
    providers.nix = {
      identifier = "gitleaks";
      packageOnly = true;
    };
  };
}
