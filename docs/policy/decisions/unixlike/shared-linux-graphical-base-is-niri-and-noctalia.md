# The shared Linux graphical base is Niri and Noctalia

date: 2026-09-23
scope: unixlike
status: accepted
issue: #332
reopen-when: Niri or Noctalia cannot provide a reliable Wayland session on both VMware and UTM, or the installed hosts require incompatible session models.
source: docs/work/unixlike/niri-noctalia-graphical-base/spec.md § Decisions

The [Niri session integration](../../../../unixlike/modules/environments/integrations/niri-session/default.nix)
combines Niri, Noctalia and idle management for graphical Linux hosts. Profiles
select the session and its exposed settings. A NixOS session can configure
system login and user services together; standalone Home supplies the user
session. Machine-specific monitors, hardware and accounts belong to the host.

Using the pinned module and package set keeps the compositor and its generated
configuration testable together. Parser checks cover the files they read.
Rendering, input and hardware acceleration are observed on the target.
