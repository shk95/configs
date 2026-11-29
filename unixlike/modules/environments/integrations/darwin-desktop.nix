{
  config,
  lib,
  ...
}: {
  environmentIntegrations.darwinDesktop = {
    targets = ["darwin"];
    modules = _: {systemModules = [config.modules.darwin.desktopDefaults];};
  };

  modules.darwin.desktopDefaults.system = {
    defaults = {
      NSGlobalDomain = {
        AppleShowAllExtensions = lib.mkDefault true;
        NSNavPanelExpandedStateForSaveMode = lib.mkDefault true;
        NSNavPanelExpandedStateForSaveMode2 = lib.mkDefault true;
      };
      finder = {
        AppleShowAllExtensions = lib.mkDefault true;
        ShowPathbar = lib.mkDefault true;
        ShowStatusBar = lib.mkDefault true;
      };
      CustomUserPreferences = {
        "com.apple.desktopservices".DSDontWriteNetworkStores = lib.mkDefault true;
        "com.apple.TextEdit".SmartQuotes = lib.mkDefault false;
      };
    };
  };
}
