# A profile font for desktop applications and Linux-side WSL text renderers.
import ../../../api/define-program.nix {
  id = "d2coding-nerd-font";
  group = "fonts";
  supply = {
    requiredClasses = ["desktop" "wsl"];
    kind = "font";
    providers.nix = {
      identifier = "nerd-fonts.d2coding";
      packageOnly = true;
    };
  };
}
