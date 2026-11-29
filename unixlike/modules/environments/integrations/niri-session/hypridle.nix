# Use the session's lock command after idle and before sleep.
_: {
  modules.homeManager.niriSession = {
    lib,
    niriSession,
    ...
  }: {
    services.hypridle = {
      enable = true;
      settings = {
        general = {
          lock_cmd = lib.mkDefault "noctalia msg session lock";
          before_sleep_cmd = lib.mkDefault "noctalia msg session lock";
        };
        listener = lib.mkDefault (lib.optional (niriSession.idle.displayOffAfter != null) {
            timeout = niriSession.idle.displayOffAfter;
            on-timeout = "niri msg action power-off-monitors";
            on-resume = "niri msg action power-on-monitors";
          }
          ++ [
            {
              timeout = niriSession.idle.lockAfter;
              on-timeout = "noctalia msg session lock";
            }
          ]);
      };
    };
  };
}
