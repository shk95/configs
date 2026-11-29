import ../../../api/define-program.nix {
  id = "neovim";
  group = "development";
  supply = {
    nativeEnable = ["programs" "neovim" "enable"];
    providers.nix.identifier = "neovim";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.neovim = {
      enable = lib.mkDefault config.providerTools.programs.neovim.nixSelected;
      withRuby = lib.mkDefault false;
      withPython3 = lib.mkDefault false;
    };
  };
}
