import ../../../api/define-program.nix {
  id = "starship";
  group = "shell";
  supply = {
    nativeEnable = ["programs" "starship" "enable"];
    providers.nix.identifier = "starship";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.starship = {
      enable = lib.mkDefault config.providerTools.programs.starship.nixSelected;
      enableZshIntegration = lib.mkDefault true;

      settings.nix_shell.heuristic = lib.mkDefault true;
    };
  };
}
