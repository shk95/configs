id: unixlike/typed-identity
statement: Provider modules use typed read-only account and Git identity options populated from the host declaration.
rationale: docs/policy/architecture.md § Unix-like domain
enforced-by: schema unixlike/modules/environments/shared/identity.nix
enforced-by: fixture unixlike/tool/checks/flake-test

The host declaration module validates the host declaration and passes the selected
identity to the program environment. Real identities live in the host repository.
