import ../../../api/define-program.nix {
  id = "zoxide";
  group = "shell";
  supply = {
    nativeEnable = ["programs" "zoxide" "enable"];
    providers.nix.identifier = "zoxide";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.zoxide = {
      enable = lib.mkDefault config.providerTools.programs.zoxide.nixSelected;
      enableZshIntegration = true;
    };
  };
}
