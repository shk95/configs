import ../../../api/define-program.nix {
  id = "lazygit";
  group = "git-tools";
  supply = {
    nativeEnable = ["programs" "lazygit" "enable"];
    providers.nix.identifier = "lazygit";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.lazygit = {
      enable = lib.mkDefault config.providerTools.programs.lazygit.nixSelected;
      enableZshIntegration = lib.mkDefault true;
      # Reverse the terminal's own foreground and background on the selected row.
      settings.gui.theme.selectedLineBgColor = lib.mkDefault ["reverse"];
      # This is the key supported by the pinned schema.
      settings.git.diffRenderers = lib.mkIf config.programs.delta.enable (lib.mkDefault [{command = "delta --paging=never";}]);
    };
    programs.delta = lib.mkIf config.programs.lazygit.enable {
      enable = lib.mkDefault true;
      options.line-numbers = lib.mkDefault true;
    };
  };
}
