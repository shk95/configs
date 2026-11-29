# Bind named program files to Home Manager after program and host selection.
{catalog}: {
  config,
  pkgs,
  osConfig ? null,
  lib,
  ...
}: let
  schema = import ./schema.nix;
  fileEntries = lib.concatLists (lib.mapAttrsToList (id: program: let
    choice = config.providerTools.programs.${id};
    native =
      if program.deployment == "system"
      then osConfig
      else config;
    nativeEnabled = program.nativeEnable == null || (native != null && lib.attrByPath program.nativeEnable false native);
    fileAvailable = name: file:
      (nativeEnabled || (choice.provider != "nix" && (file ? source || (choice.files.${name}.source or null) != null)))
      && (file.when or (_: true)) config;
    resolve = name: file: let
      target =
        if builtins.isFunction file.target
        then file.target config
        else file.target;
      override = choice.files.${name} or {};
      xdg = target ? xdg;
      path = target.xdg or target.home;
      key =
        if xdg
        then "${config.xdg.configHome}/${path}"
        else path;
      source =
        if override.source or null != null
        then lib.mkOverride 90 override.source
        else if file ? source
        then lib.mkDefault file.source
        else null;
      mode =
        if override.mode or null != null
        then override.mode
        else file.mode or "symlink";
    in
      if file ? adapter
      then {
        inherit id name mode;
        inherit (choice) capture;
        original = override.source or null;
        adapter = file.adapter pkgs;
        owner = "programs.${id}.files.${name}";
      }
      else
        assert schema.validTarget target || throw "programs.${id}.files.${name}: invalid relative file target"; {
          inherit id name key xdg path source mode;
          inherit (choice) capture;
          original = config.home.file.${key}.source;
          live = "${config.home.homeDirectory}/${config.home.file.${key}.target}";
          absolute =
            if xdg
            then key
            else "${config.home.homeDirectory}/${path}";
          owner = "programs.${id}.files.${name}";
        };
  in
    lib.optionals (program.files != {} && choice.enable)
    (lib.mapAttrsToList resolve (lib.filterAttrs fileAvailable program.files)))
  catalog);
  ordinary = builtins.filter (file: !(file ? adapter)) fileEntries;
  targets = builtins.groupBy (file: file.absolute) ordinary;
  captured = builtins.filter (file: file.capture && file.mode == "editable") fileEntries;
  unique = map (
    path: let
      owners = targets.${path};
      ancestor = lib.findFirst (other: lib.hasPrefix (other + "/") path) null (builtins.attrNames targets);
    in
      if ancestor != null
      then throw "Program file ${path} is inside another file target ${ancestor}"
      else if builtins.length owners == 1
      then builtins.head owners
      else throw "Multiple program files own ${path}: ${lib.concatMapStringsSep ", " (file: file.owner) owners}"
  ) (builtins.attrNames targets);
  placements = xdg:
    lib.listToAttrs (map (file:
      lib.nameValuePair file.path (
        lib.optionalAttrs (file.source != null) {inherit (file) source;}
        // lib.optionalAttrs (file.mode == "editable") {enable = false;}
      )) (builtins.filter (file: file.xdg == xdg && (file.source != null || file.mode == "editable")) unique));
in {
  imports = [./editable-files.nix];
  options.providerTools.managedProgramFiles = lib.mkOption {
    type = lib.types.attrs;
    readOnly = true;
    internal = true;
  };
  options.providerTools.captureRoot = lib.mkOption {
    type = lib.types.nullOr lib.types.path;
    default = null;
    description = "Evaluated source root of the host checkout for writable capture destinations.";
  };
  config = {
    home.packages = lib.optional (captured != []) (import ./capture.nix {
      inherit pkgs lib captured;
      root = config.providerTools.captureRoot;
    });
    providerTools.managedProgramFiles = lib.mapAttrs (_: files:
      lib.listToAttrs (map (file:
        lib.nameValuePair file.name {
          inherit (file) mode;
          target = file.absolute or null;
          adapter = file ? adapter;
          capture = file.capture && file.mode == "editable";
        })
      files)) (builtins.groupBy (file: file.id) fileEntries);
    providerTools.editableTargets = lib.sort builtins.lessThan (map (file: file.key) (builtins.filter (file: file.mode == "editable") unique));
    assertions =
      map (file: {
        assertion = (config.home.file.${file.key}.source or null) != null;
        message = "${file.owner} requires a source or a Home Manager declaration for ${file.absolute}";
      })
      unique;
    xdg.configFile = placements true;
    home.file = lib.mkMerge [
      (placements false)
      (lib.genAttrs config.providerTools.editableTargets (_: {enable = false;}))
    ];
  };
}
