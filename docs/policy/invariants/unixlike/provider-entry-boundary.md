id: unixlike/provider-entry-boundary
statement: Unix-like provider operations bind the provider flake. The provider exposes no machine activation or generation selection recipes.
rationale: docs/policy/architecture.md § Unix-like domain
enforced-by: schema Justfile
enforced-by: fixture unixlike/tool/checks/just-entry-test
enforced-by: fixture unixlike/tool/checks/just_entry_test.py
owner: Unix-like maintainer

Active host utilities retain their own effects and explicit-request boundary.
Menu grouping supplies neither host authorization nor native runtime evidence.
