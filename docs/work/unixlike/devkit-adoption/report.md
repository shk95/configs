# Selected devkit adoption evidence
kind: report
spec: docs/work/unixlike/devkit-adoption/spec.md
status: done

## Acceptance

| ID | State | Evidence |
| --- | --- | --- |
| AC1 | verified | The selected and unselected configurations evaluated on aarch64-darwin, aarch64-linux and x86_64-linux. The generated shells registered the keys on macOS. Zsh retained its Vi slash search. A local Atuin entry written under a Zsh session was searchable under a Nushell session. In interactive Nushell, Ctrl-R searched and recalled an entry, while Ctrl-T and Alt-C inserted a path and changed directory. The three generated Yazi wrappers followed a path with spaces provided by a test Yazi command. Nushell registered the package's zoxide completions. |
| AC2 | verified | All platform selections evaluated. On macOS the generated Git, lazygit, gwq and Herdr files and the Nix Commitizen wrapper built. The picker found a real ghq repository and a gwq worktree, and the Git alias staged literal conflict paths containing spaces, newlines, a leading dash and pathspec punctuation. Git LFS settings parsed, and `git cz --version` loaded the adapter. Lazygit accepted the generated YAML and Alt-C invoked a `git-cz` test substitute in its Files panel. Herdr validated Ctrl-B and reordered two workspaces on an isolated server. |
| AC3 | verified | Both selections built and started with the project-authored runtime, Solarized Osaka, eight enabled LSP configurations and 38 available Treesitter parsers. The generated Fish formatter and Lazygit key appeared only with their programs enabled. Saving a Fish buffer formatted it through the declared executable. Copilot was absent. |
| AC4 | verified | The provider suite, formatting and lint passed. The programs fixture checked 59 selections and inventory cases. The payload check parsed all 16 registered files. Work record validation and path classification passed. |

## Provider selections

- Zsh, Fish and Nushell offer `standardKeybindings` and `projectSearch`
  separately. The project picker uses the selected ghq and/or gwq providers.
- ghq and gwq each offer `developmentLayout`. Herdr offers `workspaceLayout`.
- Neovim offers `developmentConfig` with the packaged runtime and default editor.
- Git offers `shortcuts`, `lfs`, `neovimDiff`, `temporaryIgnores` and
  `deltaDecorations`. Lazygit offers `compactUi` and `solarizedDiff`.
  Selecting Commitizen alongside lazygit adds Alt-C in the Files panel.
- Fish and Nushell load Starship, the Lazygit directory handoff, and the
  nix-index hook when selected together with those programs. Both append local
  executables and put active mise shims last. Zellij reads the live session
  configuration in each shell. Fish also has eza aliases and Ghostty integration.

## Evidence limits

The provider work started from `a37007b`. The Neovim runtime implements the
selected behavior with Neovim and plugin APIs. Native builds and focused
runtime checks used aarch64-darwin. The Linux evidence is evaluation.
Host selection and activation are outside this verification.
