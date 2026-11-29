# Every payload declares its format and is parsed

date: 2026-08-16
scope: unixlike
status: accepted
source: 9f1e8ce:docs/status.md § Payloads were verified by nobody

A Nix expression can successfully copy a file that the target program cannot
parse. The [payload manifest](../../../../unixlike/payloads.json) associates
module assets with their formats. The [payload check](../../../../unixlike/tool/checks/payloads)
checks coverage and invokes the corresponding parsers with the locked tools.
Windows declares its own parsers in its manifest and runs them in its own
verification environment.
