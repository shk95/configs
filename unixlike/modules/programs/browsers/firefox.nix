import ../../../api/define-program.nix {
  id = "firefox";
  group = "browsers";
  supply = {
    platforms = ["x86_64-linux" "aarch64-linux"];
    requiredClasses = ["linuxGraphical"];
    nativeEnable = ["programs" "firefox" "enable"];
    providers.nix.identifier = "firefox";
  };
  modules.homeManager.linuxGraphical = {
    config,
    lib,
    ...
  }: {
    programs.firefox = {
      enable = lib.mkDefault config.providerTools.programs.firefox.nixSelected;
      configPath = "${config.xdg.configHome}/mozilla/firefox";
    };
  };
}
