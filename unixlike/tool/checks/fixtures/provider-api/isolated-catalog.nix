{
  provider,
  programFile,
}: let
  inherit (provider.lib) defineProgram mkProgramCatalog;
  empty = mkProgramCatalog [];
  catalog = mkProgramCatalog [programFile];
  program = import programFile;
  rejects = value: !(builtins.tryEval value).success;
  rejectsSupply = supply: rejects (defineProgram (program // {inherit supply;}));
  extended = catalog.extend {
    extensions.external-hello = {
      files.supplement = {
        target.xdg = "hello/extra";
        source = programFile;
      };
      preferences = {
        friendly.home.sessionVariables.GREETING = "hi";
        first.programs.git.ignores = ["first"];
        second.programs.git.ignores = ["second"];
        third.programs.git.ignores = ["third"];
      };
    };
  };
  compose = collection: selections:
    (provider.inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = provider.inputs.nixpkgs.legacyPackages.x86_64-linux;
      modules =
        [
          collection.modules.homeManager.shared
          {
            home = {
              username = "example";
              homeDirectory = "/home/" + "example";
              stateVersion = "25.11";
            };
          }
        ]
        ++ map collection.selectPrograms selections;
    }).config;
  home = collection: programs: compose collection [{inherit programs;}];
  request = preferences: {programs.external-hello = {inherit preferences;};};
  selectedGroup.groups.examples = true;
  first = request ["first" "second"];
  second = request ["second" "third"];
  composed = compose extended [selectedGroup first second first];
  uniqueEffects = c: let
    actual = builtins.filter (v: builtins.elem v ["first" "second" "third"]) c.programs.git.ignores;
    reported = c.providerTools.programs.external-hello.preferences;
  in
    actual == reported && builtins.length actual == 3;
  dormant = compose extended [first];
  disabled = compose extended [first selectedGroup {programs.external-hello.enable = false;}];
  homeConfig = home catalog {
    external-hello.enable = true;
    external-hello.preferences = ["greeting"];
  };
  customized = home extended {
    external-hello = {
      enable = true;
      preferences = ["friendly"];
      files.greeting = {
        source = programFile;
        mode = "symlink";
      };
      files.supplement.mode = "editable";
    };
  };
  adapterCatalog = extended.extend {extensions.external-hello.files.settings.adapter = _: ["fixture-adapter"];};
  adapterFiles = selections: (compose adapterCatalog selections).providerTools.programs.external-hello.files;
  sourceChoice.programs.external-hello.files.settings.source = programFile;
  editableChoice.programs.external-hello.files.settings.mode = "editable";
  rejectedSelection = choice: rejects (home extended {external-hello = choice;}).home.activationPackage.drvPath;
in {
  channels = import ./channels.nix {inherit provider program;};
  inheritsOnlyExplicitDefinitions =
    builtins.attrNames catalog.programs
    == ["external-hello"]
    && (empty.extend {programs = [programFile];}).contract == catalog.contract;
  emptyCatalog =
    empty.contract.programSelection.programs
    == {}
    && empty.contract.programSelection.groups == {}
    && empty.contract.programSelection.programOptions.enable.default == null;
  validatesBeforeRegistration =
    rejectsSupply {}
    && rejectsSupply {
      providers = {};
    }
    && rejectsSupply (program.supply // {profiles = ["unknown"];})
    && rejectsSupply (program.supply // {providers.nix = {};})
    && !(rejectsSupply (program.supply // {providers = program.supply.providers // {mise.identifier = "fixture:hello";};}))
    && rejects (mkProgramCatalog [program programFile]);
  preferencesCompose =
    uniqueEffects composed
    && uniqueEffects (compose extended [second first selectedGroup])
    && (compose extended [selectedGroup first]).programs.git.ignores == ["first" "second"]
    && (compose extended [selectedGroup (request ["second" "first"])]).programs.git.ignores == ["second" "first"]
    && !dormant.providerTools.programs.external-hello.requested
    && dormant.providerTools.programs.external-hello.preferences == ["first" "second"]
    && dormant.programs.git.ignores == []
    && disabled.programs.git.ignores == []
    && !disabled.providerTools.programs.external-hello.enable
    && rejectedSelection {preferences = ["typo"];};
  applied =
    homeConfig.home.sessionVariables.GREETING
    == "hello"
    && homeConfig.home.sessionVariables.EXTERNAL_MODULE == "loaded"
    && builtins.any (row: row.id == "external-hello" && row.selected && row.identifier == "hello") homeConfig.providerTools.inventory
    && builtins.match ".*[.]drv" homeConfig.home.activationPackage.drvPath != null;
  independentFilePlacement =
    homeConfig.providerTools.editableTargets
    == [".greeting"]
    && !homeConfig.home.file.".greeting".enable
    && customized.home.sessionVariables.GREETING == "hi"
    && customized.home.file.".greeting".enable
    && toString customized.home.file.".greeting".source == toString programFile
    && customized.providerTools.editableTargets == ["${customized.xdg.configHome}/hello/extra"]
    && !customized.xdg.configFile."hello/extra".enable
    && builtins.match ".*[.]drv" customized.home.activationPackage.drvPath != null
    && (home extended {external-hello.enable = false;}).providerTools.editableTargets == []
    && !(catalog.contract.programSelection.programs.external-hello.files ? supplement)
    && extended.contract.programSelection.programs.external-hello.files.supplement.mode == "symlink";
  composesAdapterFile =
    (adapterFiles [sourceChoice editableChoice]).settings
    == {
      mode = "editable";
      source = programFile;
    }
    && rejects (builtins.deepSeq (adapterFiles [sourceChoice]) true);
  rejectsInvalidFiles =
    rejectedSelection {files.misspelled.mode = "symlink";}
    && rejectedSelection {files.greeting.mode = "copy";}
    && rejectedSelection {files.greeting.source = builtins.dirOf programFile;}
    && rejectedSelection {
      enable = false;
      files.misspelled.mode = "editable";
    }
    && rejects (catalog.extend {extensions.unknown = {};})
    && rejects (catalog.extend {extensions.external-hello.files.greeting = {target.home = "other";};})
    && rejects (catalog.extend {extensions.external-hello.preferences.greeting = {};})
    && rejects (catalog.extend {extensions.external-hello.files.escape.target.home = "../escape";})
    && rejects
    (home (extended.extend {extensions.external-hello.files.orphan.target.home = ".orphan";})
      {external-hello.enable = true;}).home.activationPackage.drvPath
    && rejects
    (home (extended.extend {extensions.external-hello.files.parent.target.xdg = "hello";})
      {external-hello.enable = true;}).home.activationPackage.drvPath
    && rejects
    (home (extended.extend {extensions.external-hello.files.conflict.target.home = ".config/hello/extra";})
      {external-hello.enable = true;}).home.activationPackage.drvPath;
  contract =
    catalog.contract.programSelection.programs.external-hello.preferences
    == ["greeting"]
    && catalog.contract.programSelection.programs.external-hello.suppliers == ["nix"];
}
