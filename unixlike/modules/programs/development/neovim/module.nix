import ../../../../api/define-program.nix {
  id = "neovim";
  group = "development";
  supply = {
    nativeEnable = ["programs" "neovim" "enable"];
    providers.nix.identifier = "neovim";
  };
  preferences.developmentConfig.providerNeovim.developmentConfig = true;
  modules.homeManager.shared = {
    config,
    lib,
    pkgs,
    ...
  }: let
    grammars = [
      "astro"
      "bash"
      "c"
      "cmake"
      "cpp"
      "css"
      "diff"
      "fish"
      "gitignore"
      "go"
      "graphql"
      "html"
      "http"
      "java"
      "javascript"
      "jsdoc"
      "json"
      "lua"
      "luadoc"
      "luap"
      "markdown"
      "markdown_inline"
      "php"
      "printf"
      "python"
      "query"
      "regex"
      "rust"
      "scss"
      "sql"
      "svelte"
      "toml"
      "tsx"
      "typescript"
      "vim"
      "vimdoc"
      "xml"
      "yaml"
    ];
    autoinstall = pkgs.vimUtils.buildVimPlugin {
      pname = "treesitter-autoinstall.nvim";
      version = "unstable-2026-11-07";
      src = pkgs.fetchFromGitHub {
        owner = "mks-h";
        repo = "treesitter-autoinstall.nvim";
        rev = "b60bd6b84ec9bd3ce6447e51bff6ffc6142f60b7";
        hash = "sha256-s/klrEOUQ9F3SLqqI7rcK7+jfZmjkTQKN0PMfLqYpNk=";
      };
      dependencies = [pkgs.vimPlugins.nvim-treesitter];
      postPatch = ''
        substituteInPlace lua/treesitter-autoinstall.lua \
          --replace-fail 'return vim.list_contains(installed, lang)' \
            'return lang ~= nil and vim.treesitter.language.add(lang)' \
          --replace-fail 'elseif not vim.list_contains(nvim_treesitter.get_available(), lang) then' \
            'else -- Unpackaged parsers are intentionally left to Nix.'
      '';
    };
    miniDiff = pkgs.vimUtils.buildVimPlugin {
      pname = "mini.diff";
      version = "unstable-2026-11-07";
      src = pkgs.fetchFromGitHub {
        owner = "craftzdog";
        repo = "mini.diff";
        rev = "da3ab33e65015819874de00f4ad8c35f45ad3f64";
        hash = "sha256-p25IIxa40odQb+IDb4Cdtag10xP5NgsQRi0jCRQxnKY=";
      };
    };

    lazygitEdit = pkgs.writeShellScript "configs-neovim-lazygit-edit" ''
      set -eu
      file=$1
      if [[ "$file" != /* ]]; then
        file="$PWD/$file"
      fi
      line=''${2:-}
      if [[ -n "$line" && ! "$line" =~ ^[0-9]+$ ]]; then
        exit 2
      fi
      if [[ -z "''${NVIM:-}" ]]; then
        if [[ -n "$line" ]]; then
          exec nvim "+$line" -- "$file"
        fi
        exec nvim -- "$file"
      fi

      nvim --server "$NVIM" --remote-send 'q'
      nvim --server "$NVIM" --remote-send '<Cmd>lua require("configs_nvim.presentation").focus_origin()<CR>'
      nvim --server "$NVIM" --remote "$file"
      if [[ -n "$line" ]]; then
        nvim --server "$NVIM" --remote-send ":$line<CR>"
      fi
    '';
  in {
    options.providerNeovim.developmentConfig = lib.mkEnableOption "the complete Neovim development configuration";
    config.programs.neovim = lib.mkMerge [
      {
        enable = lib.mkDefault config.providerTools.programs.neovim.nixSelected;
        withRuby = lib.mkDefault false;
        withPython3 = lib.mkDefault false;
      }
      (lib.mkIf config.providerNeovim.developmentConfig {
        defaultEditor = lib.mkDefault true;
        plugins = with pkgs.vimPlugins; [
          solarized-osaka-nvim
          mini-icons
          snacks-nvim
          trouble-nvim
          lualine-nvim
          incline-nvim
          codediff-nvim
          tiny-cmdline-nvim
          conform-nvim
          (nvim-treesitter.withPlugins (available: map (name: available.${name}) grammars))
          autoinstall
          mini-pairs
          miniDiff
          blink-cmp
          todo-comments-nvim
          gitsigns-nvim
          gitlinker-nvim
          nvim-highlight-colors
          nvim-lspconfig
          mason-nvim
          mason-tool-installer-nvim
          oil-nvim
        ];
        extraPackages = with pkgs; [
          git
          ripgrep
          fd
          nodejs
          tree-sitter
          lua-language-server
          prettier
          prettierd
          selene
          shellcheck
          shfmt
          stylua
          vscode-langservers-extracted
          oxlint
          oxfmt
          tailwindcss-language-server
          vtsls
          rust-analyzer
          glsl_analyzer
        ];
        initLua = ''
          local runtime = "${./runtime}"
          vim.opt.runtimepath:prepend(runtime)
          ${lib.optionalString config.programs.lazygit.enable ''
            vim.g.configs_lazygit_edit = "${lazygitEdit}"
          ''}
          ${lib.optionalString config.programs.fish.enable ''
            vim.g.configs_fish_indent = "${config.programs.fish.package}/bin/fish_indent"
          ''}
          dofile(runtime .. "/init.lua")
        '';
      })
    ];
  };
}
