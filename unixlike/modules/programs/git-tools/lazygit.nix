import ../../../api/define-program.nix {
  id = "lazygit";
  group = "git-tools";
  preferences = {
    compactUi.programs.lazygit.settings = {
      gui = {
        mouseEvents = false;
        scrollHeight = 30;
      };
      git.autoFetch = false;
    };
    solarizedDiff.providerLazygit.solarizedDiff = true;
  };
  supply = {
    nativeEnable = ["programs" "lazygit" "enable"];
    providers.nix.identifier = "lazygit";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    options.providerLazygit.solarizedDiff = lib.mkEnableOption "a selectable Solarized diff renderer";
    config = {
      programs.lazygit = {
        enable = lib.mkDefault config.providerTools.programs.lazygit.nixSelected;
        enableZshIntegration = lib.mkDefault true;
        enableFishIntegration = lib.mkDefault config.programs.fish.enable;
        enableNushellIntegration = lib.mkDefault config.programs.nushell.enable;
        settings = {
          # Reverse the terminal's own foreground and background on the selected row.
          gui.theme.selectedLineBgColor = lib.mkDefault ["reverse"];
          git.diffRenderers = lib.mkIf config.programs.delta.enable (lib.mkDefault (
            [{command = "delta --paging=never";}]
            ++ lib.optional config.providerLazygit.solarizedDiff {
              name = "Solarized";
              command = ''delta --dark --syntax-theme="Solarized (dark)" --paging=never'';
            }
          ));
          customCommands = lib.mkIf config.providerTools.programs.commitizen.enable [
            {
              key = "<alt+c>";
              command = "git cz";
              description = "Commit with Commitizen";
              context = "files";
              loadingText = "Opening Commitizen";
              output = "terminal";
            }
          ];
        };
      };
      programs.delta = lib.mkIf config.programs.lazygit.enable {
        enable = lib.mkDefault true;
        options.line-numbers = lib.mkDefault true;
      };
    };
  };
}
