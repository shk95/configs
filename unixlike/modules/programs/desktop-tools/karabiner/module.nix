# INV unixlike/host-written-payload-projected
# INV unixlike/composition-in-one-place
let
  selected = config:
    config.providerDarwin.appSettings.enable
    && config.providerDarwin.appSettings.karabiner
    && builtins.elem "karabiner-elements" config.providerDarwin.homebrew.casks;
  unitFile = unit: {
    adapter = pkgs: ["${pkgs.python3}/bin/python3" "-B" "${./.}/adapter.py" "--projection" unit];
    when = selected;
  };
in
  import ../../../../api/define-program.nix {
    id = "karabiner-elements";
    group = "desktop-tools";
    files = {
      karabiner = unitFile "karabiner";
      symbolicHotkeys = unitFile "symbolic-hotkeys";
    };
    supply = {
      requiredClasses = ["darwin"];
      platforms = ["aarch64-darwin"];
      providers = {
        homebrew = {
          identifier = "karabiner-elements";
          kind = "cask";
        };
      };
    };
    modules.homeManager.darwin = {
      pkgs,
      lib,
      config,
      ...
    }: let
      contract = builtins.fromJSON (builtins.readFile ./units.json);
      validation = import ./_validation.nix {inherit lib contract;};
      program = config.providerTools.programs.karabiner-elements;
      inherit (program) files;
      enabled = name: program.enable && selected config && (files.${name}.mode or null) == "editable";
      settings = name: unit: fallback: let
        source = files.${name}.source or null;
        doc = validation.document unit source;
      in
        if source == null || doc.source == "configs"
        then fallback
        else pkgs.writeText "${unit}-host-settings.json" (builtins.toJSON doc.settings);
      karabiner = enabled "karabiner";
      hotkeys = enabled "symbolicHotkeys";
    in {
      options.providerDarwin.appSettings.karabiner = lib.mkOption {
        type = lib.types.bool;
        default = true;
      };
      config = {
        home.activation = lib.mkIf (karabiner || hotkeys) {
          karabinerDesiredState = lib.hm.dag.entryAfter ["writeBoundary"] ''
            run ${pkgs.python3}/bin/python3 \
              ${./.}/adapter.py apply \
              ${lib.optionalString karabiner "--unit karabiner --settings ${settings "karabiner" "karabiner" ./karabiner.json}"} \
              ${lib.optionalString hotkeys "--unit symbolic-hotkeys --settings ${settings "symbolicHotkeys" "symbolic-hotkeys" ./symbolic-hotkeys.json}"}
          '';
        };
      };
    };
  }
