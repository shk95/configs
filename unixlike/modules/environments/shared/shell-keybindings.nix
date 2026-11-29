_: {
  modules.homeManager.shared = {
    config,
    lib,
    pkgs,
    ...
  }: let
    selectors = config.providerShellKeys;
    enabled = shell: config.programs.${shell}.enable;
    standard = shell: enabled shell && selectors.${shell}.standard;
    fzf = config.programs.fzf;
    atuin = config.programs.atuin;
    ghq = config.providerTools.programs.ghq.enable;
    gwq = config.providerTools.programs.gwq.enable;
    projectSearch = shell: enabled shell && selectors.${shell}.projectSearch && fzf.enable && (ghq || gwq);
    fzfCommand = lib.getExe fzf.package;

    keys = {
      delete = {
        fish = "ctrl-d";
        zsh = "^D";
        nu = "control char_d";
      };
      edit = {
        fish = "ctrl-o";
        zsh = "^O";
        nu = "control char_o";
      };
      history = {
        fish = "ctrl-r";
        zsh = "^R";
        nu = "control char_r";
      };
      paths = {
        fish = "ctrl-t";
        nu = "control char_t";
      };
      directory = {
        fish = "alt-c";
        nu = "alt char_c";
      };
      project = {
        fish = "ctrl-f";
        zsh = "^F";
        nu = "control char_f";
      };
    };

    projectPicker = pkgs.writeShellScript "configs-select-project" ''
      {
        ${lib.optionalString ghq ''
        ${lib.getExe pkgs.ghq} list -p | while IFS= read -r path; do
          printf '%s\0' "$path"
        done
      ''}
        ${lib.optionalString gwq ''
        ${lib.getExe pkgs.gwq} list -g --json | ${lib.getExe pkgs.jq} -j '.[]? | .path, "\u0000"'
      ''}
      } | ${lib.getExe' pkgs.coreutils "sort"} -zu \
        | ${fzfCommand} --read0 --print0 --layout=reverse --no-multi
    '';

    fishBindings =
      lib.optionalAttrs (standard "fish") ({
          ${keys.delete.fish} = "delete-char";
          ${keys.edit.fish} = "edit_command_buffer";
        }
        // lib.optionalAttrs (atuin.enable && atuin.enableFishIntegration) {
          ${keys.history.fish} = "_atuin_search";
        }
        // lib.optionalAttrs fzf.enable {
          ${keys.paths.fish} = "__configs_fish_insert_paths";
          ${keys.directory.fish} = "__configs_fish_change_directory";
        })
      // lib.optionalAttrs (projectSearch "fish") {
        ${keys.project.fish} = "__configs_fish_select_project";
      };
    fishBindingsFor = mode:
      lib.mapAttrs' (name: command: lib.nameValuePair "${mode}-${name}" {inherit name command mode;}) fishBindings;

    nuBinding = name: key: event: let
      inherit (builtins) elemAt;
      parts = lib.splitString " " key;
    in {
      inherit name event;
      modifier = elemAt parts 0;
      keycode = elemAt parts 1;
      mode = ["vi_insert" "vi_normal"];
    };
    nuCommand = cmd: {
      send = "executehostcommand";
      inherit cmd;
    };
    nuHistory = standard "nushell" && atuin.enable && atuin.enableNushellIntegration;
    nuBindings =
      lib.optionals (standard "nushell") ([
          (nuBinding "configs_delete" keys.delete.nu {edit = "delete";})
          (nuBinding "configs_edit" keys.edit.nu {send = "openeditor";})
        ]
        ++ lib.optionals fzf.enable [
          (nuBinding "configs_paths" keys.paths.nu (nuCommand "__configs_insert_paths"))
          (nuBinding "configs_directory" keys.directory.nu (nuCommand "__configs_change_directory"))
        ])
      ++ lib.optional (projectSearch "nushell")
      (nuBinding "configs_project" keys.project.nu (nuCommand "__configs_select_project"));
  in {
    options.providerShellKeys = lib.genAttrs ["zsh" "fish" "nushell"] (shell: {
      standard = lib.mkEnableOption "standard interactive keys in ${shell}";
      projectSearch = lib.mkEnableOption "the optional project picker key in ${shell}";
    });

    config = lib.mkMerge [
      (lib.mkIf (standard "zsh" && atuin.enable && atuin.enableZshIntegration) {
        programs.fzf.historyWidget.zsh.command = lib.mkDefault "";
      })

      (lib.mkIf (standard "zsh" || projectSearch "zsh") {
        programs.zsh.initContent = lib.mkOrder 1200 ''
          ${lib.optionalString (standard "zsh") ''
            autoload -Uz edit-command-line
            zle -N edit-command-line
            for keymap in emacs viins vicmd; do
              bindkey -M "$keymap" "${keys.delete.zsh}" delete-char
              bindkey -M "$keymap" "${keys.edit.zsh}" edit-command-line
            done
            unset keymap
            ${lib.optionalString (atuin.enable && atuin.enableZshIntegration) ''
              bindkey -M emacs "${keys.history.zsh}" atuin-search
              bindkey -M viins "${keys.history.zsh}" atuin-search-viins
              bindkey -M vicmd "${keys.history.zsh}" atuin-search-vicmd
            ''}
          ''}
          ${lib.optionalString (projectSearch "zsh") ''
            __configs_zsh_select_project() {
              local selected
              if IFS= read -r -d "" selected < <(${projectPicker}); then
                builtin cd -- "$selected" && BUFFER=""
              fi
              zle reset-prompt
            }
            zle -N __configs_zsh_select_project
            for keymap in emacs viins vicmd; do
              bindkey -M "$keymap" "${keys.project.zsh}" __configs_zsh_select_project
            done
            unset keymap
          ''}
        '';
      })

      (lib.mkIf (fishBindings != {}) {
        programs.fish.binds = fishBindingsFor "default" // fishBindingsFor "insert";
      })
      (lib.mkIf (standard "fish" && fzf.enable) {
        programs.fish.functions = {
          __configs_fish_insert_paths = ''
            set -lx FZF_DEFAULT_COMMAND ""
            set -l paths (${fzfCommand} --walker=file,dir,follow,hidden --layout=reverse --scheme=path --multi --print0 | string split0)
            if set -q paths[1]
                commandline --insert (string join ' ' -- (string escape -- $paths))" "
            end
            commandline -f repaint
          '';
          __configs_fish_change_directory = ''
            set -lx FZF_DEFAULT_COMMAND ""
            set -l selected (${fzfCommand} --walker=dir,follow,hidden --layout=reverse --no-multi --print0 | string split0)
            if set -q selected[1]; and builtin cd -- "$selected[1]"
                commandline --replace ""
            end
            commandline -f repaint
          '';
        };
      })
      (lib.mkIf (projectSearch "fish") {
        programs.fish.functions.__configs_fish_select_project = ''
          set -l selected (${projectPicker} | string split0)
          if set -q selected[1]; and builtin cd -- "$selected[1]"
              commandline --replace ""
          end
          commandline -f repaint
        '';
      })

      (lib.mkIf (nuBindings != [] || nuHistory) {
        programs.nushell.extraConfig = lib.mkOrder 2500 ''
          ${lib.optionalString (standard "nushell" && fzf.enable) ''
            def __configs_insert_paths [] {
              let output = (with-env {FZF_DEFAULT_COMMAND: ""} {
                ^${fzfCommand} --walker=file,dir,follow,hidden --layout=reverse --scheme=path --multi --print0 | complete
              })
              if $output.exit_code == 0 and ($output.stdout | is-not-empty) {
                let paths = ($output.stdout | split row (char nul) | where {|path| $path != ""} | each {|path| $path | to nuon} | str join " ")
                commandline edit --insert $"($paths) "
              }
            }

            def --env __configs_change_directory [] {
              let output = (with-env {FZF_DEFAULT_COMMAND: ""} {
                ^${fzfCommand} --walker=dir,follow,hidden --layout=reverse --no-multi --print0 | complete
              })
              if $output.exit_code == 0 and ($output.stdout | is-not-empty) {
                cd ($output.stdout | split row (char nul) | first)
                commandline edit --replace ""
              }
            }
          ''}
          ${lib.optionalString (projectSearch "nushell") ''
            def --env __configs_select_project [] {
              let output = (^${projectPicker} | complete)
              if $output.exit_code == 0 and ($output.stdout | is-not-empty) {
                cd ($output.stdout | split row (char nul) | first)
                commandline edit --replace ""
              }
            }
          ''}
          $env.config.keybindings = ($env.config.keybindings | append ${lib.hm.nushell.toNushell {} nuBindings})
          ${lib.optionalString nuHistory ''
            let history_binding = (${lib.hm.nushell.toNushell {} (nuBinding "configs_history" keys.history.nu (nuCommand ""))} | update event.cmd (_atuin_search_cmd))
            $env.config.keybindings = ($env.config.keybindings | append $history_binding)
          ''}
        '';
      })
    ];
  };
}
