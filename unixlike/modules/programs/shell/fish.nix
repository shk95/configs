import ../../../api/define-program.nix {
  id = "fish";
  group = "shell";
  supply = {
    nativeEnable = ["programs" "fish" "enable"];
    providers.nix.identifier = "fish";
  };
  preferences = {
    standardKeybindings.providerShellKeys.fish.standard = true;
    projectSearch.providerShellKeys.fish.projectSearch = true;
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: let
    selected = config.providerTools.programs.fish.nixSelected;
  in {
    config = lib.mkMerge [
      {programs.fish.enable = lib.mkDefault selected;}
      (lib.mkIf (selected && config.programs.fish.enable) {
        home.shell.enableFishIntegration = lib.mkDefault false;
        programs = {
          direnv.enableFishIntegration = lib.mkDefault true;
          fish = {
            shellInit = ''
              if not contains -- "$HOME/.local/bin" $PATH
                set -gx PATH $PATH "$HOME/.local/bin"
              end
            '';
            interactiveShellInit = ''
              set -g fish_greeting
              set -g fish_key_bindings fish_vi_key_bindings
            '';
          };
        };
      })
    ];
  };
}
