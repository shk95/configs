# Prefer Ghostty, then WezTerm, among enabled graphical terminals.
{config, ...}: {
  environmentIntegrations.ghosttyFirst = {
    targets = ["nixos" "home"];
    graphical = true;
    modules = _: {homeModules = [config.modules.homeManager.ghosttyFirst];};
  };

  modules.homeManager.ghosttyFirst = {
    config,
    lib,
    ...
  }: let
    terminals =
      lib.optional config.programs.ghostty.enable "com.mitchellh.ghostty.desktop"
      ++ lib.optional config.programs.wezterm.enable "org.wezfurlong.wezterm.desktop";
  in {
    xdg.terminal-exec.settings = lib.mkIf (terminals != []) {
      default = lib.mkDefault terminals;
      niri = lib.mkDefault terminals;
    };
  };
}
