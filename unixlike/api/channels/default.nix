{
  nix = {
    inherit (import ../supply-schema.nix) platforms;
    validate = supply: let
      unknown = builtins.attrNames (builtins.removeAttrs supply ["identifier" "platforms" "packageOnly" "systemPackage" "install"]);
    in
      unknown == [] || throw "Unknown Nix supply field ${builtins.head unknown} for ${supply.identifier}";
    executable = {
      lib,
      package,
      name,
      ...
    }:
      lib.getExe' package name;
  };
}
