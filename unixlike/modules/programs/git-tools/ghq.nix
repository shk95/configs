import ../../../api/define-program.nix {
  id = "ghq";
  group = "git-tools";
  supply.providers.nix = {
    identifier = "ghq";
    packageOnly = true;
  };
  preferences.developmentLayout.programs.git.settings.ghq.root = "~/Developments/.ghq";
}
