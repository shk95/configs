import ../../../api/define-program.nix {
  id = "nushell";
  group = "shell";
  supply = {
    nativeEnable = ["programs" "nushell" "enable"];
    providers.nix.identifier = "nushell";
  };
  preferences = {
    standardKeybindings.providerShellKeys.nushell.standard = true;
    projectSearch.providerShellKeys.nushell.projectSearch = true;
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: let
    selected = config.providerTools.programs.nushell.nixSelected;
  in {
    config = lib.mkMerge [
      {programs.nushell.enable = lib.mkDefault selected;}
      (lib.mkIf (selected && config.programs.nushell.enable) {
        home.shell.enableNushellIntegration = lib.mkDefault false;
        programs = {
          direnv.enableNushellIntegration = lib.mkDefault true;
          nushell = {
            loadSessionVariables = lib.mkDefault true;
            extraEnv = ''
              let local_bin = ($env.HOME | path join ".local" "bin")
              if ($local_bin not-in $env.PATH) {
                $env.PATH = ($env.PATH | append $local_bin)
              }
            '';
            settings = {
              edit_mode = lib.mkDefault "vi";
              show_banner = lib.mkDefault false;
            };
          };
        };
      })
    ];
  };
}
