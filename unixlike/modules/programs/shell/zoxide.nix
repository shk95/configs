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
      enableFishIntegration = lib.mkDefault config.programs.fish.enable;
      enableNushellIntegration = lib.mkDefault config.programs.nushell.enable;
    };
    programs.nushell.extraConfig =
      lib.mkIf
      (config.programs.zoxide.enable && config.programs.zoxide.enableNushellIntegration)
      (lib.mkBefore ''
        source ${config.programs.zoxide.package}/share/nushell/vendor/autoload/zoxide.nu
      '');
  };
}
