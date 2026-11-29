{
  config,
  lib,
  ...
}: {
  environmentIntegrations.niriSession = {
    targets = ["nixos" "home"];
    graphical = true;
    options = {
      login.showClock = lib.mkEnableOption "a clock on the NixOS login screen";
      login.rememberSession = lib.mkEnableOption "remembering the last user and session";
      idle.displayOffAfter = lib.mkOption {
        type = lib.types.nullOr lib.types.ints.positive;
        default = null;
        description = "Seconds of inactivity before switching the monitors off.";
      };
      idle.lockAfter = lib.mkOption {
        type = lib.types.ints.positive;
        default = 900;
        description = "Seconds of inactivity before locking the session.";
      };
      recoverAfterHeadless = lib.mkEnableOption "refreshing the user session when returning from a headless generation";
      koreanInput = lib.mkEnableOption "the Hangul input method with a US keyboard";
      fileAssociations = lib.mkEnableOption "desktop file associations for the selected session applications";
    };
    modules = {
      settings,
      target,
    }: let
      session = {_module.args.niriSession = settings;};
    in
      assert target == "nixos" || !(settings.login.showClock || settings.login.rememberSession) || throw "niriSession.login requires NixOS"; {
        homeModules = [session config.modules.homeManager.niriSession];
        systemModules = lib.optionals (target == "nixos") [session config.modules.nixos.niriSession];
      };
  };
}
