{
  pkgs,
  lib,
  root,
  captured,
}: let
  captureEntry = file: let
    source = toString file.original;
    prefix = toString root + "/";
  in
    if root == null || file.original == null || !(lib.hasPrefix prefix source)
    then throw "${file.owner}: capture requires a source in the host checkout (captureRoot)"
    else
      {
        inherit (file) id name;
        destination = builtins.unsafeDiscardStringContext (lib.removePrefix prefix source);
        baseline = builtins.path {
          path = file.original;
          name = "capture-baseline";
        };
      }
      // (
        if file ? adapter
        then assert builtins.isList file.adapter && file.adapter != [] && builtins.all builtins.isString file.adapter || throw "${file.owner}: adapter must return a command argument list"; {inherit (file) adapter;}
        else {inherit (file) live;}
      );
  entries = map captureEntry captured;
  destinations = map (entry: entry.destination) entries;
  captureManifest = assert lib.length destinations == lib.length (lib.unique destinations) || throw "Multiple captured settings share a host source";
    pkgs.writeText "capture-manifest.json" (builtins.toJSON entries);
in
  pkgs.writeShellApplication {
    name = "configs-capture";
    runtimeInputs = [pkgs.git];
    text = ''
      exec ${pkgs.python3}/bin/python3 ${./capture.py} ${captureManifest} "$@"
    '';
  }
