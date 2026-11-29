import ../../../api/define-program.nix {
  id = "claude-code";
  group = "agents";
  supply = {
    defaults = {
      linux = "mise";
      darwin = "homebrew";
    };
    providers = {
      mise.identifier = "aqua:anthropics/claude-code";
      homebrew = {
        platforms = ["aarch64-darwin"];
        identifier = "claude-code";
        kind = "cask";
      };
    };
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    home.sessionVariables = lib.mkIf config.providerTools.programs.claude-code.enable {
      DISABLE_AUTOUPDATER = "1";
    };
  };
}
