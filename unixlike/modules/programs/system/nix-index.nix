import ../../../api/define-program.nix {
  id = "nix-index";
  group = "system";
  supply = {
    nativeEnable = ["programs" "nix-index" "enable"];
    providers.nix.identifier = "nix-index";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.nix-index = {
      enable = lib.mkDefault config.providerTools.programs.nix-index.nixSelected;
      enableZshIntegration = true;
      enableFishIntegration = lib.mkDefault config.programs.fish.enable;
      enableNushellIntegration = lib.mkDefault config.programs.nushell.enable;
    };
  };
}
