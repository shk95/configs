import ../../../api/define-program.nix {
  # a modern replacement for `ls`
  id = "eza";
  group = "files";
  supply = {
    nativeEnable = ["programs" "eza" "enable"];
    providers.nix.identifier = "eza";
  };
  modules.homeManager.shared = {
    config,
    lib,
    ...
  }: {
    programs.eza = {
      enable = lib.mkDefault config.providerTools.programs.eza.nixSelected;
      enableZshIntegration = lib.mkDefault true;
      enableFishIntegration = lib.mkDefault config.programs.fish.enable;
      # Preserve Nushell's structured ls output.
      enableNushellIntegration = lib.mkDefault false;
      git = lib.mkDefault true;
    };
  };
}
