import ../../../api/define-program.nix {
  id = "git";
  group = "git-tools";
  preferences = {
    linearHistory.programs.git.settings = {
      push.autoSetupRemote = true;
      pull.rebase = true;
    };
    shortcuts.providerGit.shortcuts = true;
    lfs.programs.git.lfs.enable = true;
    neovimDiff.providerGit.neovimDiff = true;
    temporaryIgnores.programs.git.ignores = [".DS_Store" "*.sw[po]" "*.dSYM"];
    deltaDecorations.providerGit.deltaDecorations = true;
  };
  supply = {
    nativeEnable = ["programs" "git" "enable"];
    providers.nix.identifier = "git";
  };
  modules.homeManager.shared = {
    lib,
    config,
    pkgs,
    ...
  }: let
    inherit (config.providerIdentity) gitName gitEmail;
    cfg = config.providerGit;
    git = lib.getExe config.programs.git.package;
    nvim = lib.getExe config.programs.neovim.finalPackage;
    unmerged = name: command:
      pkgs.writeShellScript name ''
        set -eu
        mapfile -d "" -t files < <(${git} diff --name-only --diff-filter=U -z)
        if (( ''${#files[@]} )); then
          exec ${command} "''${files[@]}"
        fi
      '';
  in {
    options.providerGit = {
      shortcuts = lib.mkEnableOption "reusable Git shortcuts";
      neovimDiff = lib.mkEnableOption "Git's Neovim diff and merge tools";
      deltaDecorations = lib.mkEnableOption "decorated delta output";
    };
    config = {
      # Preserve a previous standalone Git config before taking over its path.
      home.activation = lib.mkIf config.programs.git.enable {
        backupExistingGitconfig = lib.hm.dag.entryBefore ["checkLinkTargets"] ''
          if [ -e "$HOME/.gitconfig" ]; then
            backup="$HOME/.gitconfig.before-home-manager.$(date +%Y%m%d%H%M%S)"
            run mv $VERBOSE_ARG "$HOME/.gitconfig" "$backup"
            echo "Moved an unmanaged ~/.gitconfig to $backup"
          fi
        '';
      };

      programs.git = {
        enable = lib.mkDefault config.providerTools.programs.git.nixSelected;
        settings = {
          user = {
            name = gitName;
            email = gitEmail;
          };
          # Render paths such as Korean filenames without octal escapes.
          core.quotepath = lib.mkDefault false;
          log.date = lib.mkDefault "iso";
          alias = lib.mkIf cfg.shortcuts ({
              d = "diff";
              co = "checkout";
              ci = "commit";
              ca = "commit -a";
              st = "status";
              br = "branch";
              ba = "branch -a";
              bm = "branch --merged";
              bn = "branch --no-merged";
              hist = ''log --pretty=format:"%Cgreen%h %Creset%cd %Cblue[%cn] %Creset%s%C(yellow)%d%C(reset)" --graph --date=relative --decorate --all'';
              llog = ''log --graph --name-status --pretty=format:"%C(red)%h %C(reset)(%cd) %C(green)%an %Creset%s%C(yellow)%d%Creset" --date=relative'';
              type = "cat-file -t";
              dump = "cat-file -p";
              add-unmerged = "!${unmerged "git-add-unmerged" "${git} --literal-pathspecs add --"}";
            }
            // lib.optionalAttrs config.programs.gh.enable {
              open = "!${lib.getExe config.programs.gh.package} browse";
            }
            // lib.optionalAttrs config.programs.neovim.enable {
              edit-unmerged = "!${unmerged "git-edit-unmerged" "${nvim} --"}";
            });
          diff.tool = lib.mkIf (cfg.neovimDiff && config.programs.neovim.enable) "nvimdiff";
          merge.tool = lib.mkIf (cfg.neovimDiff && config.programs.neovim.enable) "nvimdiff";
        };
      };
      programs.delta = lib.mkIf config.programs.git.enable {
        enable = lib.mkDefault true;
        enableGitIntegration = lib.mkDefault true;
        options =
          {line-numbers = lib.mkDefault true;}
          // lib.optionalAttrs cfg.deltaDecorations {
            features = "decorations";
            syntax-theme = "Monokai Extended";
            side-by-side = false;
            decorations = {
              commit-decoration-style = "blue ol";
              commit-style = "raw";
              file-style = "omit";
              hunk-header-decoration-style = "blue box";
              hunk-header-file-style = "red";
              hunk-header-line-number-style = "#067a00";
              hunk-header-style = "file line-number syntax";
            };
          };
      };
    };
  };
}
