{
  id,
  group,
  supply,
  modules ? {},
  channels ? {},
  files ? {},
  preferences ? {},
}: let
  nonEmpty = x: builtins.isString x && x != "";
  strings = xs: builtins.isList xs && builtins.all nonEmpty xs;
  providers = supply.providers or {};
  validProvider = name: let
    p = providers.${name};
  in
    nonEmpty name
    && builtins.isAttrs p
    && nonEmpty (p.identifier or null)
    && strings (p.platforms or [])
    && builtins.isBool (p.packageOnly or false)
    && (!(p ? systemPackage) || (name == "nix" && strings p.systemPackage && p.systemPackage != []))
    && (let
      install = p.install or {};
      hooks =
        ["home" "nixos" "darwin"]
        ++ (
          if name == "upstream"
          then ["executable" "readyAfter"]
          else []
        );
    in
      builtins.isAttrs install
      && builtins.removeAttrs install hooks == {}
      && builtins.all builtins.isFunction (builtins.attrValues install)
      && (!(p.packageOnly or false) || !(install ? home))
      && (name != "upstream" || (supply.executables or []) == [] || install ? executable)
      && (name != "upstream" || builtins.any (target: builtins.hasAttr target install) ["home" "nixos" "darwin"]));
  defaults = supply.defaults or {};
  validDefault = os:
    builtins.elem os ["linux" "darwin"]
    && nonEmpty defaults.${os}
    && builtins.hasAttr defaults.${os} providers;
  fileSchema = import ./files/schema.nix;
  validFile = name: (nonEmpty name && fileSchema.validFile files.${name}) || throw "programs.${id}.files.${name}: invalid file declaration";
  supplyFields = ["providers" "defaults" "platforms" "requiredClasses" "kind" "deployment" "executables" "nativeEnable"];
  unknownFields = builtins.attrNames (builtins.removeAttrs supply supplyFields);
  nativeEnable = supply.nativeEnable or null;
in
  assert nonEmpty id || throw "program requires a nonempty id";
  assert nonEmpty group || throw "program ${id} requires a nonempty group";
  assert builtins.isAttrs supply || throw "program ${id} requires a supply attribute set";
  assert strings (supply.executables or []) && builtins.all (s: builtins.match "[A-Za-z0-9_+.-]+" s != null && s != "." && s != "..") (supply.executables or []) || throw "program ${id}: expected executable basenames";
  assert builtins.length (supply.executables or []) == builtins.length (builtins.attrNames (builtins.groupBy (s: s) (supply.executables or []))) || throw "program ${id}: duplicate executable name";
  assert unknownFields == [] || throw "program ${id}: unknown supply field ${builtins.head unknownFields}";
  assert builtins.isAttrs providers && providers != {} || throw "program ${id} must declare at least one supplier";
  assert builtins.all validProvider (builtins.attrNames providers) || throw "program ${id} has an invalid supplier declaration";
  assert builtins.isAttrs defaults && builtins.all validDefault (builtins.attrNames defaults) || throw "program ${id} has an invalid default supplier";
  assert strings (supply.platforms or []) && strings (supply.requiredClasses or []) || throw "program ${id} has invalid platforms or required classes";
  assert nonEmpty (supply.kind or "program") || throw "program ${id} has an invalid kind";
  assert nativeEnable == null || (strings nativeEnable && nativeEnable != []) || throw "program ${id} has an invalid native enable path";
  assert builtins.elem (supply.deployment or "home") ["home" "system"] || throw "program ${id} has an invalid deployment";
  assert builtins.isAttrs channels || throw "program ${id} requires named channel definitions";
  assert builtins.isAttrs modules || builtins.isFunction modules || throw "program ${id} requires native modules";
  assert builtins.isAttrs files && builtins.all validFile (builtins.attrNames files) || throw "program ${id} requires named file definitions with a home or XDG target";
  assert builtins.isAttrs preferences && builtins.all builtins.isAttrs (builtins.attrValues preferences) || throw "program ${id} requires named preference settings"; {
    inherit id group supply modules preferences files channels;
  }
