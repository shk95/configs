_: {
  modules.homeManager.niriSession = {
    config,
    lib,
    osConfig ? {},
    niriSession,
    ...
  }: {
    xdg.mimeApps.defaultApplications = lib.mkIf niriSession.fileAssociations (lib.mapAttrs (_: lib.mkDefault) (
      lib.optionalAttrs (builtins.elem "nixos" config.providerTools.classes && (osConfig.programs.thunar.enable or false)) {"inode/directory" = ["thunar.desktop"];}
      // lib.optionalAttrs config.providerTools.programs.imv.enable {
        "image/gif" = ["imv.desktop"];
        "image/jpeg" = ["imv.desktop"];
        "image/png" = ["imv.desktop"];
        "image/webp" = ["imv.desktop"];
      }
      // lib.optionalAttrs config.programs.firefox.enable {
        "application/pdf" = ["firefox.desktop"];
        "text/html" = ["firefox.desktop"];
        "x-scheme-handler/http" = ["firefox.desktop"];
        "x-scheme-handler/https" = ["firefox.desktop"];
      }
      // lib.optionalAttrs config.programs.mpv.enable {
        "audio/*" = ["mpv.desktop"];
        "video/*" = ["mpv.desktop"];
      }
    ));
  };
}
