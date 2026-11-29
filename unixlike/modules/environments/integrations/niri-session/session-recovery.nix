# A headless generation may leave the user bus and DISPLAY pointing at stale services.
_: {
  modules.homeManager.niriSession = {
    lib,
    pkgs,
    niriSession,
    ...
  }: {
    home.activation = lib.mkIf niriSession.recoverAfterHeadless {
      reloadDconfServices = lib.hm.dag.entryBefore ["dconfSettings"] ''
        if [[ -v DBUS_SESSION_BUS_ADDRESS ]]; then
          ${pkgs.systemd}/bin/busctl --user call \
            org.freedesktop.DBus /org/freedesktop/DBus \
            org.freedesktop.DBus ReloadConfig
        fi
      '';
      discardStaleXDisplay = lib.hm.dag.entryBefore ["onFilesChange"] ''
        if [[ -v DISPLAY ]] && ! ${pkgs.xrdb}/bin/xrdb -query >/dev/null 2>&1; then
          unset DISPLAY
        fi
      '';
    };
  };
}
