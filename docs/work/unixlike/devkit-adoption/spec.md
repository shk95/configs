# Adopt selected devkit tools in the Unix-like provider
kind: spec
date: 2026-11-29
scope: unixlike
status: approved
review-by: 2026-12-13

Adopt the agreed devkit features in the existing provider checkout. The host
consumer can select the programs and preferences later. Use the pinned Nix
inputs, normal Home Manager settings and the existing program API.

## Acceptance

| ID | Criterion | Required lanes |
| --- | --- | --- |
| AC1 | Fish, Nushell and Zsh expose the standard key preference and separate optional project search. Starship, direnv, Yazi, zoxide and local Atuin connect only to the applicable enabled shells. | evaluation, native runtime |
| AC2 | ghq, gwq, Herdr and Commitizen are independently available. Herdr offers the reviewed behavior with Ctrl-B. Git, delta and lazygit offer their agreed preferences, with lazygit Alt-C reserved for enabled Commitizen. | evaluation, build, native runtime |
| AC3 | The Neovim preference supplies the editor and development configuration. Copilot is absent, and Fish and lazygit integrations follow their effective selections. | evaluation, build, native runtime |
| AC4 | Provider checks pass for the selected changes, and the outcome stays in the Unix-like working tree. | review, evaluation |

pnpm and the standalone devkit launcher remain outside this work. Host
selection, release publication and activation are separate outcomes.
