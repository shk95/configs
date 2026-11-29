# Validate the reusable Niri session configuration. Consumers can supply their own source.
_: {
  modules.homeManager.niriSession = {
    config,
    lib,
    pkgs,
    ...
  }: let
    defaultText = ''
      ${lib.optionalString (config.configs.niri.repeatDelayMs != null) ''
        input {
            keyboard {
                repeat-delay ${toString config.configs.niri.repeatDelayMs}
            }
        }
      ''}
      spawn-at-startup "noctalia"
      binds {
          ${lib.optionalString config.xdg.terminal-exec.enable ''Mod+Return { spawn "xdg-terminal-exec"; }''}
          Ctrl+Alt+L { spawn "noctalia" "msg" "session" "lock"; }
          Mod+Escape allow-inhibiting=false { toggle-keyboard-shortcuts-inhibit; }

          Mod+Left { focus-column-left; }
          Mod+Right { focus-column-right; }
          Mod+Up { focus-window-up; }
          Mod+Down { focus-window-down; }
          Mod+Ctrl+Left { move-column-left; }
          Mod+Ctrl+Right { move-column-right; }
          Mod+Ctrl+Up { move-window-up; }
          Mod+Ctrl+Down { move-window-down; }
          Mod+Q repeat=false { close-window; }
          Ctrl+Alt+Delete { quit; }

          XF86AudioRaiseVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-up"; }
          XF86AudioLowerVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-down"; }
          XF86AudioMute allow-when-locked=true { spawn "noctalia" "msg" "volume-mute"; }
          XF86AudioMicMute allow-when-locked=true { spawn "noctalia" "msg" "mic-mute"; }
          XF86AudioPlay allow-when-locked=true { spawn "noctalia" "msg" "media" "toggle"; }
          XF86AudioStop allow-when-locked=true { spawn "noctalia" "msg" "media" "pause"; }
          XF86AudioPrev allow-when-locked=true { spawn "noctalia" "msg" "media" "previous"; }
          XF86AudioNext allow-when-locked=true { spawn "noctalia" "msg" "media" "next"; }
          XF86MonBrightnessUp allow-when-locked=true { spawn "noctalia" "msg" "brightness-up"; }
          XF86MonBrightnessDown allow-when-locked=true { spawn "noctalia" "msg" "brightness-down"; }
      }
      layer-rule {
          match namespace="^noctalia-backdrop"
          place-within-backdrop true
      }
    '';

    rawConfig = pkgs.writeText "niri-config.kdl" config.configs.niri.configText;
    validatedConfig =
      pkgs.runCommand "validated-niri-config.kdl" {
        nativeBuildInputs = [pkgs.niri];
      } ''
        niri validate -c ${rawConfig}
        cp ${rawConfig} "$out"
      '';
  in {
    options.configs.niri.configText = lib.mkOption {
      type = lib.types.str;
      default = defaultText;
      description = "Niri KDL to validate and install for this session.";
    };
    options.configs.niri.repeatDelayMs = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      description = "Delay in milliseconds before Niri repeats a held key; null keeps Niri's default.";
    };

    config = {
      home.packages = [pkgs.xwayland-satellite];
      xdg.configFile."niri/config.kdl".source = lib.mkDefault validatedConfig;
    };
  };
}
