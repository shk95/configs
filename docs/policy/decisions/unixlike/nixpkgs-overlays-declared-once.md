# nixpkgs overlays are declared once for every flavour

date: 2026-09-05
scope: unixlike
status: accepted
issue: #175
reopen-when: A flavour needs an overlay the others must not see.

Declare package configuration and overlays once in the [provider package settings](../../../../unixlike/provider/nixpkgs.nix).
Standalone Home imports nixpkgs with these settings. On NixOS and Darwin the
system package set also supplies the managed home. Repeating the declarations
by target could resolve the same program differently on different hosts.

Overlay names determine the application order independently of module discovery
order. A platform-specific overlay must therefore guard its own package changes
when evaluated on another target.
