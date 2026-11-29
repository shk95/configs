import ../../../api/define-program.nix {
  id = "herdr";
  group = "terminal-multiplexers";
  supply.providers.nix = {
    identifier = "herdr";
    packageOnly = true;
  };
  files.config = {
    target.xdg = "herdr/config.toml";
    when = config: config.providerHerdr.workspaceLayout || (config.providerTools.programs.herdr.files.config.source or null) != null;
  };
  preferences.workspaceLayout.providerHerdr.workspaceLayout = true;
  modules.homeManager.shared = {
    config,
    lib,
    pkgs,
    ...
  }: let
    herdr = lib.getExe pkgs.herdr;
    jq = lib.getExe pkgs.jq;
    move = pkgs.writeScript "herdr-move-workspace" ''
      #!${lib.getExe pkgs.python3}
      import json
      import os
      import socket
      import subprocess
      import sys

      direction = {"up": -1, "down": 1}[sys.argv[1]]
      workspaces = json.loads(subprocess.check_output(["${herdr}", "workspace", "list"]))["result"]["workspaces"]
      active = os.environ["HERDR_ACTIVE_WORKSPACE_ID"]
      position = next((i for i, workspace in enumerate(workspaces) if workspace["workspace_id"] == active), None)
      if position is None:
          sys.exit("Herdr workspace is no longer present")
      target = position + direction
      if 0 <= target < len(workspaces):
          request = {"id": "move", "method": "workspace.move",
                     "params": {"workspace_id": active, "insert_index": target + (direction > 0)}}
          with socket.socket(socket.AF_UNIX) as connection:
              connection.settimeout(5)
              connection.connect(os.environ["HERDR_SOCKET_PATH"])
              connection.sendall(json.dumps(request).encode() + b"\n")
              with connection.makefile("rb") as replies:
                  response = json.loads(replies.readline())
          if response.get("error") is not None:
              sys.exit(str(response["error"]))
    '';
    graphical = lib.elem "desktop" config.providerTools.classes;
    darwin = pkgs.stdenv.hostPlatform.isDarwin;
    opener =
      if darwin
      then "/usr/bin/open"
      else lib.getExe' pkgs.xdg-utils "xdg-open";
    command = key: type: value: {
      inherit key type;
      command = value;
    };
  in {
    options.providerHerdr.workspaceLayout = lib.mkEnableOption "the Herdr workspace layout and keyboard shortcuts";
    config.xdg.configFile."herdr/config.toml" = lib.mkIf config.providerHerdr.workspaceLayout {
      source = (pkgs.formats.toml {}).generate "herdr-config.toml" {
        onboarding = false;
        update = {
          version_check = false;
          manifest_check = false;
        };
        theme.name = "solarized";
        ui = {
          pane_gaps = false;
          hide_tab_bar_when_single_tab = true;
          tab_bar_position = "bottom";
          copy_on_select = false;
          sidebar_start_collapsed = true;
          sidebar_width = 20;
          window_title = "{workspace}: {terminal_title}";
          sidebar.agents.rows_by_agent.claude = [["state_icon" "machine" "workspace" "tab"] ["terminal_title_stripped"]];
          sound.agents.claude = "off";
        };
        terminal.new_cwd = "follow";
        experimental.pane_history = true;
        keys = {
          prefix = "ctrl+b";
          reload_config = "prefix+r";
          resize_mode = "prefix+shift+r";
          detach = "prefix+d";
          rename_tab = "prefix+comma";
          close_tab = "prefix+&";
          move_tab_previous = "ctrl+shift+left";
          move_tab_next = "ctrl+shift+right";
          copy_mode = "prefix+[";
          last_pane = "prefix+;";
          focus_pane_left = ["prefix+h" "ctrl+shift+h"];
          focus_pane_down = ["prefix+j" "ctrl+shift+j"];
          focus_pane_up = ["prefix+k" "ctrl+shift+k"];
          focus_pane_right = ["prefix+l" "ctrl+shift+l"];
          previous_workspace = ["ctrl+shift+[" "ctrl+{"];
          next_workspace = ["ctrl+shift+]" "ctrl+}"];
          split_vertical = ["prefix+|" "prefix+%" "prefix+backslash"];
          split_horizontal = ["prefix+minus" ''prefix+"'' "prefix+_"];
          goto = "prefix+u";
          open_notification_target = "prefix+shift+o";
          command =
            [
              (command "prefix+e" "shell" ''
                ${herdr} pane list | ${jq} -r --arg tab "$HERDR_ACTIVE_TAB_ID" --arg pane "$HERDR_ACTIVE_PANE_ID" \
                  '.result.panes[] | select(.tab_id == $tab and .pane_id != $pane) | .pane_id' |
                  while IFS= read -r pane; do ${herdr} pane close "$pane"; done
              '')
              (command "ctrl+shift+up" "shell" "${move} up")
              (command "ctrl+shift+down" "shell" "${move} down")
            ]
            ++ lib.mapAttrsToList
            (key: direction: command "prefix+shift+${key}" "shell" ''${herdr} pane resize --direction ${direction} --pane "$HERDR_ACTIVE_PANE_ID"'')
            {
              h = "left";
              j = "down";
              k = "up";
              l = "right";
            }
            ++ lib.optional (darwin || graphical)
            (command "prefix+o" "shell" ''${opener} "$HERDR_ACTIVE_PANE_CWD"'')
            ++ lib.optional config.programs.lazygit.enable
            (command "prefix+g" "pane" ''cd "$HERDR_ACTIVE_PANE_CWD" && lazygit'');
        };
      };
    };
  };
}
