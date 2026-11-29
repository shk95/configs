{
  id = "external-hello";
  group = "examples";
  supply = {
    providers.nix = {
      identifier = "hello";
      packageOnly = true;
    };
  };
  files.greeting = {
    target.home = ".greeting";
    mode = "editable";
  };
  modules.homeManager.shared.home = {
    sessionVariables.EXTERNAL_MODULE = "loaded";
    file.".greeting".text = "generated greeting";
  };
  preferences.greeting.home.sessionVariables.GREETING = "hello";
}
