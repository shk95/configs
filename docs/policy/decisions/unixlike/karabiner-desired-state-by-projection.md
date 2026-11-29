# Karabiner desired state is compared and applied by projection

date: 2026-09-05
scope: unixlike
status: accepted
issue: #177
reopen-when: Karabiner writes host state below the top level of `karabiner.json`, so a declared key would carry both desired state and runtime state.

Karabiner rewrites its JSON and macOS stores unrelated shortcuts beside the
managed ones. Replacing an entire observed document would adopt runtime state
or overwrite settings outside the host's selection.

The [unit declaration](../../../../unixlike/modules/programs/desktop-tools/karabiner/units.json)
identifies the members the adapter owns. Comparison, application and capture
use that projection. Arrays in an owned unit are compared as a whole.
For capture, the deployed source, live values and checkout can have changed
independently. Conflicting edits require review before saving host source.
The [capture API](../../../../unixlike/api/README.md#capture-editable-settings)
describes the profile settings and the preview/save commands.

Parser checks and fixture observations establish document behavior. Device
input, macOS permissions and driver behavior require evidence on the host.
