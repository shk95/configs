# Adapters return native module config for the selected channel.
{
  platforms ? null,
  commands ? [],
  requires ? {},
  executable ? null,
  activate ? null,
  readyAfter ? (_: []),
  validate ? (_: true),
  home ? null,
  nixos ? null,
  darwin ? null,
  applied ? (_: true),
  deployment ? null,
  defaultVersion ? null,
}:
assert builtins.isAttrs requires
&& builtins.all (r:
    builtins.isAttrs r
    && builtins.attrNames r == ["executable" "program"]
    && builtins.all (s: builtins.isString s && s != "") (builtins.attrValues r)) (builtins.attrValues requires);
assert builtins.all (f: f == null || builtins.isFunction f) [executable activate] && builtins.isFunction readyAfter;
assert platforms == null || (builtins.isList platforms && platforms != [] && builtins.all builtins.isString platforms);
assert builtins.isList commands && builtins.all (s: builtins.isString s && s != "") commands;
assert builtins.isFunction validate && builtins.isFunction applied;
assert builtins.all (hook: hook == null || builtins.isFunction hook) [home nixos darwin];
assert builtins.elem deployment [null "home" "system"];
assert defaultVersion == null || builtins.isString defaultVersion;
  {inherit commands requires executable activate readyAfter validate home nixos darwin applied deployment defaultVersion;}
  // (
    if platforms == null
    then {}
    else {inherit platforms;}
  )
