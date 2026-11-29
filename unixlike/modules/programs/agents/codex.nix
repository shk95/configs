import ../../../api/define-program.nix {
  id = "codex";
  group = "agents";
  supply = {
    defaults = {
      linux = "mise";
      darwin = "homebrew";
    };
    providers = {
      mise.identifier = "aqua:openai/codex";
      homebrew = {
        platforms = ["aarch64-darwin"];
        identifier = "codex";
        kind = "cask";
      };
    };
  };
}
