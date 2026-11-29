id: unixlike/eval-covers-every-host
statement: Provider verification evaluates its program API and platform module contributions independently of a host repository.
rationale: docs/policy/architecture.md § Unix-like domain
enforced-by: tool unixlike/tool/checks/evaluate
enforced-by: fixture unixlike/tool/checks/host-api-test
enforced-by: fixture unixlike/tool/checks/flake-test
enforced-by: fixture unixlike/tool/checks/external-consumer-test

The provider evaluates program selection and a standalone catalog consumed by
Home Manager. The host API suite evaluates the provider’s constructors with a disposable
consumer. The private consumer evaluates every declared machine output.
