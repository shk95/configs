# INV unixlike/composition-in-one-place
let
  # A bare `zellij` starts the asset's `session_name` with
  # `attach_to_session`, and Zellij takes that path through
  # `attach_by_name`, which asks only whether a live session of that
  # name exists: an exited one is not consulted, so a new session starts under
  # the old name instead of resurrecting it. `zellij attach --create <name>`
  # also reads the serialised layout and resurrects before it creates, so the
  # shell sends a bare call there. Read the deployed KDL at invocation time so
  # editing its session_name does not require rebuilding the shell function.
  kdl = builtins.readFile ./config.kdl;
in
  import ../../../../api/define-program.nix {
    id = "zellij";
    group = "terminal-multiplexers";
    files.config = {
      target.xdg = "zellij/config.kdl";
      mode = "editable";
    };
    supply = {
      nativeEnable = ["programs" "zellij" "enable"];
      providers.nix.identifier = "zellij";
    };
    modules.homeManager.shared = {
      config,
      lib,
      pkgs,
      ...
    }: let
      sessionReader = pkgs.python3.withPackages (packages: [packages.kdl-py]);
      configFile = "${config.xdg.configHome}/zellij/config.kdl";
      inherit (config.programs.zellij) enable;
    in {
      programs = {
        zellij = {
          enable = lib.mkDefault config.providerTools.programs.zellij.nixSelected;
          package = pkgs.zellij;
          extraConfig = lib.mkDefault kdl;
        };

        # Install the Zsh wrapper before the shared interactive shell setup.
        zsh.initContent = lib.mkIf enable (lib.mkOrder 999 ''
          zellij() {
            if (( $# == 0 )); then
              ${sessionReader}/bin/python3 ${./zellij-session} ${lib.escapeShellArg configFile}
            else
              command zellij "$@"
            fi
          }
        '');
        fish.functions.zellij = lib.mkIf (enable && config.programs.fish.enable) ''
          if set -q argv[1]
            command zellij $argv
          else
            ${sessionReader}/bin/python3 ${./zellij-session} ${lib.escapeShellArg configFile}
          end
        '';
        nushell.extraConfig = lib.mkIf (enable && config.programs.nushell.enable) ''
          def --wrapped zellij [...args: string] {
            if ($args | is-empty) {
              ^${sessionReader}/bin/python3 ${./zellij-session} ${lib.hm.nushell.toNushell {} configFile}
            } else {
              ^zellij ...$args
            }
          }
        '';
      };
    };
  }
