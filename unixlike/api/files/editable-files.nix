# INV unixlike/editable-file-generation-backup
{
  config,
  lib,
  pkgs,
  ...
}: let
  selected = config.providerTools.editableTargets;
  files = map (name: config.home.file.${name}) selected;
  manifest = pkgs.writeText "editable-files.json" (builtins.toJSON {
    schemaVersion = 1;
    home = config.home.homeDirectory;
    inherit (builtins) storeDir;
    lock = "${config.xdg.stateHome}/configs/editable-files.lock";
    files =
      map (file: {
        target = "${config.home.homeDirectory}/${file.target}";
        source = toString (config.lib.file.sourceStorePath file);
        executable = file.executable == true;
      })
      files;
  });
  command = lib.escapeShellArgs [
    "${pkgs.python3}/bin/python3"
    "${./editable-files}"
    "--manifest"
    manifest
    "--diff"
    "${pkgs.diffutils}/bin/diff"
    "--nix-store"
    "${pkgs.nix}/bin/nix-store"
  ];
in {
  options.providerTools.editableTargets = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    readOnly = true;
    internal = true;
  };
  config = lib.mkIf (selected != []) {
    assertions =
      map (file: {
        assertion = !file.recursive && !file.force;
        message = "INV unixlike/editable-file-generation-backup: editable files cannot use recursive or force placement (${file.target}).";
      })
      files;
    home.activation = {
      checkEditableFiles = lib.hm.dag.entryBefore ["writeBoundary"] ''
        ${command} --check
      '';
      installEditableFiles = lib.hm.dag.entryBetween ["linkGeneration"] ["writeBoundary"] ''
        run ${command} --generation "$newGenPath"
      '';
      onEditableFilesChange = lib.hm.dag.entryAfter ["linkGeneration" "installEditableFiles"] (
        lib.concatMapStrings (file:
          lib.optionalString (file.onChange != "") ''
            if [[ ! -v DRY_RUN ]]; then
              ${file.onChange}
            fi
          '')
        files
      );
    };
  };
}
