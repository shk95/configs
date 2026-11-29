import ../../../api/define-program.nix {
  id = "gh";
  group = "git-tools";
  supply = {
    nativeEnable = ["programs" "gh" "enable"];
    providers.nix.identifier = "gh";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.gh = {
      enable = lib.mkDefault config.providerTools.programs.gh.nixSelected;
    };
  };
}
