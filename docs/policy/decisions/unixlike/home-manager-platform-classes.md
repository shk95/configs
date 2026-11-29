# Home Manager platform classes are overlays

date: 2026-08-12
scope: unixlike
status: accepted
source: 9f1e8ce:docs/status.md § Unix-like Home Manager and package ownership
source: 9f1e8ce:docs/status.md § Unix-like desktop boundary

A home can need shared settings and several platform or environment overlays
at once. The [environment entry point](../../../../unixlike/modules/environments/default.nix)
selects the classes for each target and context. WSL receives a CLI environment;
a graphical Linux home can receive desktop and Linux-specific modules together.
Putting those conditions in one place keeps individual feature modules independent
of machine names. Optional program groups and session integrations are selected
by host profiles.
