import ../../../api/define-program.nix {
  id = "flatpak";
  group = "package-managers";
  supply = {
    platforms = ["x86_64-linux" "aarch64-linux"];
    executables = ["flatpak"];
    providers.nix = {
      identifier = "flatpak";
      packageOnly = true;
      systemPackage = ["services" "flatpak" "package"];
      install = {
        nixos = {
          pkgs,
          lib,
          ...
        }: {
          services.flatpak.enable = true;
          xdg.portal = {
            enable = true;
            extraPortals = lib.mkDefault [pkgs.xdg-desktop-portal-gtk];
            config.common.default = lib.mkDefault ["*"];
          };
        };
      };
    };
  };
  channels.flatpak = {
    validate = supply:
      builtins.match "[a-zA-Z][a-zA-Z0-9_-]*(\\.[a-zA-Z0-9_-]+){2,}" supply.identifier
      != null
      && builtins.isString (supply.remote or "flathub")
      && builtins.match "[a-zA-Z0-9][a-zA-Z0-9._-]*" (supply.remote or "flathub") != null
      && (!(supply ? remoteUrl) || (builtins.isString supply.remoteUrl && builtins.match "https://.+" supply.remoteUrl != null));
    commands = ["flatpak"];
    activate = {
      tools,
      lib,
      requests,
      ...
    }: let
      flatpak = lib.escapeShellArg tools.flatpak;
      remote = r: r.supply.remote or "flathub";
      remoteUrl = r:
        r.supply.remoteUrl or (
          if remote r == "flathub"
          then "https://dl.flathub.org/repo/flathub.flatpakrepo"
          else null
        );
      setup = name: entries: let
        urls = lib.unique (builtins.filter (url: url != null) (map remoteUrl entries));
        url = lib.head (urls ++ [null]);
      in
        if builtins.length urls > 1
        then throw "flatpak: conflicting remote URLs for ${name}"
        else
          lib.optionalString (url != null) ''
            run ${flatpak} remote-add --user --if-not-exists ${lib.escapeShellArgs [name url]} || exit 1
          '';
      byApp = builtins.groupBy (r: r.supply.identifier) requests;
      apps = lib.mapAttrsToList (id: entries:
        if builtins.length (lib.unique (map remote entries)) == 1
        then builtins.head entries
        else throw "flatpak: conflicting remotes for ${id}")
      byApp;
      install = r: ''
        run ${flatpak} install --user --noninteractive --assumeyes --app ${lib.escapeShellArgs [(remote r) r.supply.identifier]} || exit 1
      '';
    in
      lib.concatStrings (lib.mapAttrsToList setup (builtins.groupBy remote requests)) + lib.concatMapStrings install apps;
  };
}
