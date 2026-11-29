# Individually selected writable files reset on switch
date: 2026-11-15
scope: unixlike
status: accepted

An editable file lets the user change a setting between activations. Each
switch installs the incoming generation and backs up the file it replaces.
The patch uses the incoming source as its baseline so it can reconstruct the
previous contents even across a rollback. An indirect GC root keeps that
baseline available as long as the backup exists.

The [backup invariant](../../invariants/unixlike/editable-file-generation-backup.md)
defines numbering, preflight and recovery after interruption. The
[file API](../../../../unixlike/api/README.md#program-owned-files-and-extensions)
describes how a host selects writable deployment. When returning a target to
symlink mode, preserve the local file before switching if Home Manager would
refuse the collision.
