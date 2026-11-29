id: unixlike/tool-supply-ownership
statement: The domain evaluator remains central to configuration and program supply, and each supplementary tool has one installation owner within its declared platform scope.
rationale: docs/policy/architecture.md § Unix-like domain
enforced-by: schema unixlike/api/program-supply.nix
enforced-by: schema unixlike/provider/system-inventory.nix
enforced-by: fixture unixlike/tool/checks/programs-test
enforced-by: fixture unixlike/tool/checks/homebrew-bootstrap-test
enforced-by: manual Unix-like maintainer review of platform, installation and configuration owners, version constraints, duplicate commands and native compatibility evidence
owner: Unix-like maintainer
decision: docs/policy/decisions/unixlike/tool-supply-separated-from-configuration.md § Tool supply is separate from configuration ownership

The evaluator resolves one supplier per requested program for the target
platform, including programs needed by a channel. Review executable lookup
and native compatibility when changing a supplier. The package-ownership
assertion covers packages declared through Nix. See the [program API](../../../../unixlike/api/README.md#supply-channels)
for channel selection and dependencies.
