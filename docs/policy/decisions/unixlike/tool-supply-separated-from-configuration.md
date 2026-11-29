# Tool supply is separate from configuration ownership

date: 2026-11-14
scope: unixlike
status: accepted
reopen-when: A chosen supplier cannot safely provide a required tool or maintained settings cannot be separated from its installation lifecycle.

The program's stable ID joins its native settings to its available suppliers.
One supplier owns installation on a given host. A host can change the supplier
while retaining its program preferences. Direct and group selections are
resolved against the catalog declared for that machine.

Externally supplied tools can update on a different schedule from the Nix
generation. Rolling back configuration may therefore leave their installed
versions unchanged. Check command resolution and native compatibility when
changing suppliers. See [tool supply and configuration](../../architecture.md#tool-supply-and-configuration).
