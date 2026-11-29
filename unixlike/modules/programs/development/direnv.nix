import ../../../api/define-program.nix {
  id = "direnv";
  group = "development";
  supply = {
    nativeEnable = ["programs" "direnv" "enable"];
    providers.nix.identifier = "direnv";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.direnv = {
      enable = lib.mkDefault config.providerTools.programs.direnv.nixSelected;
      enableZshIntegration = true;
      nix-direnv.enable = true;
    };
  };
}
