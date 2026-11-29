# Merge native program fragments by module class and stable source order.
{orderKey ? (file: file)}: {lib, ...}: let
  inherit (lib) mapAttrs mkOption sort types;
  keyedByFile = module:
    module
    // {
      imports = sort (a: b: let
        aFile = a._file or "";
        bFile = b._file or "";
        aConcern = orderKey aFile;
        bConcern = orderKey bFile;
      in
        if aConcern == bConcern
        then aFile < bFile
        else aConcern < bConcern)
      (module.imports or []);
    };

  # Give each collected module its evaluator class and a diagnostic location.
  classed = class:
    mkOption {
      type = types.lazyAttrsOf types.deferredModule;
      default = {};
      apply = mapAttrs (name: module: {
        _class = class;
        _file = "modules.${class}.${name}";
        imports = [(keyedByFile module)];
      });
      description = "${class} module fragments, merged from every file that defines one.";
    };
in {
  options.modules = {
    homeManager = classed "homeManager";
    nixos = classed "nixos";
    darwin = classed "darwin";
  };
}
