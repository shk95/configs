# INV unixlike/composition-in-one-place
# INV unixlike/import-order-independence
# Stable fragment keys preserve the merge order of list-valued options when
# discovery order changes or a program moves to another selection group.
import ../api/module-classes.nix {
  orderKey = file: let
    program = builtins.match ".*/modules/programs/[^/]+/(.*)" file;
  in
    if program == null
    then "environment/${file}"
    else "program/${builtins.head program}";
}
