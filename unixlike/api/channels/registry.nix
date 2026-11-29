{
  lib,
  defineChannel,
  programs,
}: let
  bind = program: name: declaration: let
    adapter = defineChannel declaration;
    inherit (adapter) commands requires;
    supported = program.supply.platforms or (import ../supply-schema.nix).platforms;
    platforms = adapter.platforms or supported;
    own = lib.genAttrs commands (executable: {
      inherit executable;
      program = program.id;
    });
    exported = program.supply.executables or [];
  in
    assert lib.all (system: builtins.elem system supported) platforms || throw "channel ${name}: unsupported owner platform";
    assert commands
    != []
    && lib.all (cmd: builtins.elem cmd exported) commands
    || throw "channel ${name}: commands must name executables exported by ${program.id}";
    assert builtins.length commands
    == builtins.length (builtins.attrNames own)
    && builtins.intersectAttrs own requires == {}
    || throw "channel ${name}: duplicate tool name";
    assert lib.all (r: (r.program or null) != program.id) (builtins.attrValues requires)
    || throw "channel ${name}: declare the owner's executables in commands";
      adapter
      // {
        inherit platforms;
        ownerProgram = program.id;
        requires = own // requires;
      };
  owners = builtins.groupBy (entry: entry.name) (lib.concatMap (program:
    lib.mapAttrsToList (name: declaration: {inherit name program declaration;}) program.channels)
  (builtins.attrValues programs));
  register = name: entries: let
    entry = builtins.head entries;
  in
    assert name != "" && !(builtins.elem name ["nix" "upstream"]) || throw "invalid or reserved channel name '${name}'";
    assert builtins.length entries == 1 || throw "channel ${name} declared by ${lib.concatMapStringsSep ", " (e: e.program.id) entries}";
      bind entry.program name entry.declaration;
in
  (lib.mapAttrs (_: defineChannel) (import ./default.nix)) // lib.mapAttrs register owners
