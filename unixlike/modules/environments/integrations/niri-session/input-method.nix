# Use Fcitx5 in the shared Wayland session.
_: {
  modules.homeManager.niriSession = {
    lib,
    pkgs,
    niriSession,
    ...
  }: {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        # Niri runs the packaged XDG autostart entry; avoid a second daemon.
        systemd.enable = false;
        waylandFrontend = true;
        addons =
          if niriSession.koreanInput
          then [pkgs.fcitx5-gtk pkgs.fcitx5-hangul pkgs.qt6Packages.fcitx5-configtool]
          else lib.mkDefault [pkgs.fcitx5-gtk pkgs.qt6Packages.fcitx5-configtool];
        settings.inputMethod = lib.mkIf niriSession.koreanInput {
          "GroupOrder"."0" = "Default";
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = "hangul";
          };
          "Groups/0/Items/0".Name = "keyboard-us";
          "Groups/0/Items/1".Name = "hangul";
        };
      };
    };
  };
}
