# Niri owns the graphical session and the portal implementation selected by
# nixpkgs' NixOS module. greetd provides a small display manager without
# importing a desktop environment.
_: {
  modules.nixos.niriSession = {
    lib,
    pkgs,
    niriSession,
    ...
  }: {
    programs = {
      niri = {
        enable = true;
        useNautilus = false;
      };
      thunar.enable = true;
    };

    services.greetd = {
      enable = true;
      settings.default_session.command = lib.mkDefault (lib.concatStringsSep " " (
        ["${pkgs.tuigreet}/bin/tuigreet"]
        ++ lib.optional niriSession.login.showClock "--time"
        ++ lib.optionals niriSession.login.rememberSession ["--remember" "--remember-user-session"]
        ++ ["--cmd" "niri-session"]
      ));
    };
  };
}
