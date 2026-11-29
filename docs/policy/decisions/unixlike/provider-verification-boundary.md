# Provider verification follows the public composition boundary

date: 2026-10-13
scope: unixlike
status: superseded
reopen-when: A provider-owned behavior cannot be adequately verified without realizing a selected artifact.

Real machines depend on private hardware and deployment state. A disposable
consumer makes the public interface testable at the provider revision.
The [verification procedure](../../../development/verification.md) gives the
current checks for both APIs. The consumer owns the evidence for a deployed
host.
