import ../../../api/define-program.nix {
  id = "atuin";
  group = "shell";
  supply = {
    nativeEnable = ["programs" "atuin" "enable"];
    providers.nix.identifier = "atuin";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.atuin = {
      enable = lib.mkDefault config.providerTools.programs.atuin.nixSelected;
      enableBashIntegration = lib.mkDefault false;
      enableZshIntegration = lib.mkDefault config.programs.zsh.enable;
      enableFishIntegration = lib.mkDefault config.programs.fish.enable;
      enableNushellIntegration = lib.mkDefault config.programs.nushell.enable;

      # Recording is independent of choosing the provider's keybinding preset.
      flags = lib.mkDefault ["--disable-ctrl-r" "--disable-up-arrow" "--disable-ai"];
      settings.auto_sync = lib.mkDefault false;
    };
  };
}
