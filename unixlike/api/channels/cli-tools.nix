{
  lib,
  normalize ? lib.id,
}: {
  # Two program IDs can refer to one package, but cannot choose different versions.
  packages = requests:
    lib.mapAttrsToList (id: entries: let
      versions = lib.unique (map (r: r.version) entries);
    in
      if builtins.length versions == 1
      then {
        inherit id;
        version = builtins.head versions;
      }
      else throw "conflicting tool versions for ${id}") (builtins.groupBy (r: normalize r.supply.identifier) requests);

  appendPath = dir: ''
    case ":$PATH:" in
      *:${lib.escapeShellArg dir}:*) ;;
      *) export PATH="$PATH":${lib.escapeShellArg dir} ;;
    esac
  '';
}
