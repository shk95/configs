import ../../../api/define-program.nix {
  id = "tealdeer";
  group = "text";
  supply = {
    nativeEnable = ["programs" "tealdeer" "enable"];
    providers.nix.identifier = "tealdeer";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.tealdeer = {
      enable = lib.mkDefault config.providerTools.programs.tealdeer.nixSelected;
      settings.display.use_pager = lib.mkDefault true;
    };
  };
}
