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
      enableFishIntegration = lib.mkDefault config.programs.fish.enable;
      enableNushellIntegration = lib.mkDefault config.programs.nushell.enable;

      settings.nix_shell.heuristic = lib.mkDefault true;
    };
  };
}
