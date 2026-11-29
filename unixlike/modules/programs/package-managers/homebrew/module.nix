import ../../../../api/define-program.nix {
  id = "homebrew";
  group = "package-managers";
  modules.darwin.environment = {lib, ...}: {
    homebrew.enableZshIntegration = lib.mkDefault true;
  };
  supply = {
    deployment = "system";
    executables = ["brew"];
    providers.upstream = {
      identifier = "brew";
      install = {
        executable = {pkgs, ...}:
          if pkgs.stdenv.hostPlatform.isDarwin
          then "/opt/homebrew/bin/brew"
          else "/home/linuxbrew/.linuxbrew/bin/brew";
        readyAfter = {
          pkgs,
          lib,
          ...
        }:
          lib.optional pkgs.stdenv.hostPlatform.isLinux "providerHomebrew";
        nixos = {
          config,
          home,
          pkgs,
          lib,
          ...
        }: let
          user = home.home.username;
          inherit (import (pkgs.path + "/nixos/lib/utils.nix") {inherit config lib pkgs;}) escapeSystemdPath;
          # Upstream install.sh and brew use FHS paths and Linux bottles.
          tools = with pkgs; [bash coreutils curl git glibc.bin util-linux gawk gnugrep gnused gnutar gzip file findutils procps];
        in {
          services.envfs = {
            enable = true;
            extraFallbackPathCommands = ''
              for dir in ${lib.escapeShellArgs (map (p: "${lib.getBin p}/bin") tools)}; do
                for binary in "$dir"/*; do
                  name="''${binary##*/}"
                  if [ -x "$binary" ] && [ ! -e "$out/$name" ]; then
                    ln -s "$binary" "$out/$name"
                  fi
                done
              done
            '';
          };
          programs.nix-ld.enable = true;
          # Only assign ownership when creating the native installation prefix.
          systemd.tmpfiles.settings."homebrew-prefix"."/home/linuxbrew/.linuxbrew".d = {
            mode = ":0755";
            user = ":${user}";
            group = ":${config.users.users.${user}.group}";
          };
          systemd.services."home-manager-${escapeSystemdPath user}" = lib.mkIf (!config.home-manager.startAsUserService) {
            requires = ["usr-bin.mount" "bin.mount"];
            after = ["usr-bin.mount" "bin.mount" "systemd-tmpfiles-setup.service" "systemd-tmpfiles-resetup.service"];
          };
        };
        home = {
          lib,
          pkgs,
          osConfig,
          ...
        }: let
          prefix = "/home/linuxbrew/.linuxbrew";
        in
          lib.mkMerge [
            {
              assertions = [
                {
                  assertion = !pkgs.stdenv.hostPlatform.isDarwin || (osConfig != null && osConfig ? homebrew);
                  message = "Homebrew on Darwin requires the nix-darwin integration for its official installer.";
                }
              ];
            }
            (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
              home.activation.providerHomebrew = lib.hm.dag.entryAfter ["writeBoundary"] ''
                (
                  export PATH="$PATH:/run/current-system/sw/bin:/usr/bin:/bin"
                  run /bin/bash ${./bootstrap.sh}
                ) || exit 1
              '';
              home.sessionVariablesExtra = ''
                case ":$PATH:" in
                  *:${prefix}/bin:*) ;;
                  *) export PATH="$PATH:${prefix}/bin" ;;
                esac
              '';
            })
          ];
        darwin = {
          config,
          home,
          lib,
          ...
        }: let
          owner =
            if config.homebrew.enable
            then config.homebrew.user
            else home.home.username;
        in {
          assertions = [
            {
              assertion = !config.homebrew.enable || config.homebrew.prefix == "/opt/homebrew";
              message = "The official Apple Silicon Homebrew package installs to /opt/homebrew.";
            }
          ];
          system.activationScripts.homebrew.text = lib.mkBefore ''
            /bin/bash ${./bootstrap.sh} ${lib.escapeShellArg owner} || exit 1
          '';
        };
      };
    };
  };
  channels.homebrew = {
    commands = ["brew"];
    executable = {
      tools,
      name,
      ...
    }: "${builtins.dirOf tools.brew}/${name}";
    deployment = "system";
    validate = supply: builtins.elem (supply.kind or null) ["formula" "cask"];
    applied = {
      config,
      supply,
      ...
    }:
      !(builtins.elem "darwin" config.providerTools.classes)
      || builtins.elem supply.identifier
      (config.providerDarwin.homebrew.${
          if supply.kind == "cask"
          then "casks"
          else "brews"
        } or [
        ]);
    activate = {
      tools,
      pkgs,
      requests,
      lib,
      ...
    }: let
      brew = lib.escapeShellArg tools.brew;
      install = r: let
        kind =
          if r.supply.kind == "formula"
          then "--formula"
          else "--cask";
        id = lib.escapeShellArg r.supply.identifier;
      in ''
        if ! ${brew} list ${kind} --versions ${id} >/dev/null; then
          run env HOMEBREW_NO_AUTO_UPDATE=1 ${brew} install ${kind} -- ${id} || exit 1
        fi
      '';
    in
      lib.optionalString (pkgs.stdenv.hostPlatform.isLinux && requests != []) ''
        (
          export PATH="$PATH:/run/current-system/sw/bin:/usr/bin:/bin"
          ${lib.concatMapStrings install requests}
        ) || exit 1
      '';
    darwin = {
      requests,
      lib,
      ...
    }: let
      names = kind: map (r: r.supply.identifier) (builtins.filter (r: r.supply.kind == kind) requests);
    in {
      homebrew = {
        enable = lib.mkDefault true;
        brews = lib.mkAfter (names "formula");
        casks = lib.mkAfter (names "cask");
      };
    };
  };
}
