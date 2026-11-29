import ../../../api/define-program.nix {
  id = "gwq";
  group = "git-tools";
  supply.providers.nix = {
    identifier = "gwq";
    packageOnly = true;
  };
  files.config = {
    # gwq 0.1.2 resolves this path directly from HOME.
    target.home = ".config/gwq/config.toml";
    mode = "editable";
    when = config: config.providerGwq.developmentLayout || (config.providerTools.programs.gwq.files.config.source or null) != null;
  };
  preferences.developmentLayout.providerGwq.developmentLayout = true;
  modules.homeManager.shared = {
    config,
    lib,
    pkgs,
    ...
  }: {
    options.providerGwq.developmentLayout = lib.mkEnableOption "the development worktree layout for gwq";
    config.home.file.".config/gwq/config.toml" = lib.mkIf config.providerGwq.developmentLayout {
      source = (pkgs.formats.toml {}).generate "gwq-config.toml" {
        worktree = {
          basedir = "~/Developments/gwq";
          auto_mkdir = true;
        };
        naming.template = "{{.Host}}/{{.Owner}}/{{.Repository}}@{{.Branch}}";
      };
    };
  };
}
