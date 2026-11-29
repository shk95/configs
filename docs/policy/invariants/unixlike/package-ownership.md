id: unixlike/package-ownership
statement: A package is declared by exactly one module: a feature module when that module generates its configuration, otherwise the program's package-only supply declaration, and a system module only when a service, activation script, or system account needs it.
rationale: docs/policy/architecture.md § Unix-like domain
enforced-by: schema unixlike/provider/package-ownership.nix
enforced-by: fixture unixlike/tool/checks/programs-test.py
decision: docs/policy/decisions/unixlike/package-ownership-by-generating-module.md § A package is owned by the module that configures it

For each home, the assertion groups package declarations by package name and
source module. Modules from evaluator inputs count as one owner. On integrated
systems it also checks packages declared by this repository against the managed
home, with exceptions for `zsh` and `nix-zsh-completions`. Review determines
whether a system service needs a package at that layer.
