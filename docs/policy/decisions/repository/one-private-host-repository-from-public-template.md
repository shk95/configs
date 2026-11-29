# One private repository owns the current Unix-like hosts

date: 2026-09-24
scope: repository
status: superseded
reopen-when: Two host groups require different repository access, review ownership or release schedules that per-host flakes and locks cannot express clearly.
source: docs/work/unixlike/host-provider-api/spec.md § Decisions

Consumers pin the framework in their own flake and use the [host API](../../../../unixlike/host-api/README.md)
to compose their machines. Machine data and access to it belong to the consumer.
