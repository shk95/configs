# Program supply

A file under `modules/programs/` returns one program value. Its attributes
are `id`, `group`, `supply`, `modules`, `preferences`, `files` and `channels`. Only the first
three are required. A module contribution can be an attribute set or a function
of `{inputs}` for a program that imports an upstream flake module.

Use this API to register programs, suppliers, named preferences and managed
files. For selecting them on a machine, see the [host API](../host-api/README.md).

## Using the program API independently

`lib.mkProgramCatalog` accepts a list of Nix file paths or program values.
A file returns the arguments to `defineProgram` or its validated result.
A new catalog includes the Nix channel. Register a channel's owner program to
use an additional supplier. For example, a consumer can define a program as
a single file:

```nix
# programs/hello.nix
{
  id = "hello";
  group = "examples";
  supply = {
    providers.nix = {identifier = "hello"; packageOnly = true;};
  };
  preferences.greeting.home.sessionVariables.GREETING = "hello";
}
```

```nix
let
  catalog = configs.lib.mkProgramCatalog [./programs/hello.nix];
in {
  imports = [
    catalog.modules.homeManager.shared
    (catalog.selectPrograms {programs.hello = {enable = true; preferences = ["greeting"];};})
  ];
}
```

`catalog.programs.hello` is the validated definition. `catalog.programCatalog.hello`
describes its resolved supply and source location. `catalog.contract.programSelection`
describes the available choices. `catalog.extend { programs = [./another-program.nix]; }` adds a definition
to that catalog. An empty list produces a valid empty catalog. Native modules are
evaluated by their respective Home Manager, NixOS or nix-darwin evaluator. For integrated deployments, import `(catalog.channelSystemModule "nixos" user)`
or its `"darwin"` equivalent into the system module graph containing Home
Manager. The host API connects these modules automatically.

The same core is available as `import ./api {inherit lib;}` with the nixpkgs
library. Pass `inputs` when a program's native modules need flake dependencies.

## Using the built-in collection

[provider.nix](../provider.nix) discovers the program files and supplies them to
`mkProgramCatalog`. The flake exposes this collection as `lib.programs` and
`lib.programCatalog`. Its `lib.extend` extends the built-in collection
and returns the program environment and preferences for the extended collection.
`lib.programEnvironment` supplies the home and system modules for the requested
platform and identity, including their state versions. The [host API](../host-api/README.md) combines them with the machine's own modules.

## Supply channels

A program declares each eligible channel in `supply.providers` alongside its
identifier for that channel. The channel owns how it installs the programs in its request list. A host
selects programs by ID. The framework applies group choices and
program overrides first, then selects one supplier per enabled program.
An explicit `programs.<id>.provider` takes precedence over the program's
`supply.defaults.linux` or `supply.defaults.darwin`. Without a default, the
framework chooses an eligible Nix supply, then a sole eligible supplementary
supplier. A program with several eligible supplementary suppliers and no eligible Nix
supply must declare a platform default when registered. An extension that
introduces this choice can add a missing `defaults.linux` or `defaults.darwin`
alongside its supplier.

Nix is always active. The Home Manager output `providerTools.channels.active`
includes Nix, selected suppliers, explicitly added channels and the suppliers of their required tools.
`providerTools.channels.requests.<channel>` lists the resolved program ID,
supplier declaration and version for each request.

Read [the evaluated contract](#inspecting-the-program-contract) for the programs,
channels and suppliers in this revision. The [Nix channel](channels/default.nix)
accepts a nixpkgs `identifier`. Supplementary channels define their fields
beside the manager that implements them, for example
[Flatpak](../modules/programs/package-managers/flatpak.nix).

### Supplying the manager program

A manager's program file defines both its installation in `supply` and the
roles it provides in `channels.<name>`. For example, the [Node.js program](../modules/programs/development/nodejs/module.nix)
exports `node` and `npm` and defines the `npm-global` adapter that calls them. Selecting the manager
by ID installs it independently. Selecting an application through a channel
also provisions its manager, while the manager's preferences, named files and
ordinary enable option follow direct and group selections.

A supplier declaration can include an `install` set of native configuration
functions (`home`, `nixos`, `darwin`). Each runs for a direct selection or a
tool dependency when that supplier is chosen. The functions receive `config`,
`home` (the managed user's Home Manager configuration), `lib` and `pkgs`. Home hooks also receive `osConfig`, the integrated system configuration or null.
An install hook that supplies a home package owns its placement.
For `packageOnly = true`, the framework places the Nix package in
`home.packages` by default. With `supply.deployment = "system"`, it places the
package in `environment.systemPackages` on NixOS or Darwin. Standalone Home
rejects a direct request for a system Nix package.

A Nix-supplied program can declare `systemPackage` as a system option path.
On an integrated target the framework uses that option's package for executable
lookup and reports it as supplied when it appears in `environment.systemPackages`.
Standalone Home uses the declared nixpkgs package.
Flatpak uses `["services" "flatpak" "package"]` on NixOS, where its installation
hook also sets up the service and portals.

Use `providers.upstream` for a program's own installer. Its `install.executable`
resolves exported command names to absolute paths, and `install.readyAfter`
lists any Home Manager activation steps that must finish before a channel can
use those commands. The resolver treats this supplier as the end of the
dependency chain. The host can select the program by ID and other programs
can require it through a channel.

### Installing Homebrew itself

Selecting the `homebrew` program, a Homebrew-supplied application, or
`channels.extra = ["homebrew"];` runs the [official installer bootstrap](../modules/programs/package-managers/homebrew/bootstrap.sh). It checks
`brew --prefix` and `brew --version` as the installation owner before downloading
anything. A working installation at the expected prefix is reused regardless of
its version. The release and SHA-256 in the script apply to initial installation
or repair. Package updates follow the host's lifecycle policy.

- On Apple Silicon, system activation runs Apple's Installer on Homebrew's
  official `.pkg` before nix-darwin runs its Brewfile. The package installs
  into `/opt/homebrew` for `homebrew.user` when Brewfile management is enabled,
  or for the managed user when only the program is selected. An existing MDM installer-user
  override must name that account.
- On Linux, the login user runs Homebrew's official noninteractive installer at
  `/home/linuxbrew/.linuxbrew`. On a standalone Linux distribution the upstream
  prerequisites, including Git and curl, and a writable prefix or working
  noninteractive sudo must be available. The bootstrap uses `flock` and
  `sha256sum`.
- On NixOS, the Homebrew program prepares the prefix for the managed user and enables
  envfs and nix-ld for the FHS paths and dynamic loader expected by upstream
  binaries. The installer and installed Homebrew tree are the upstream Linux
  distribution. The bootstrap script can also run directly on a conventional
  Linux host without Nix.

[Upstream installation guide](https://docs.brew.sh/Installation)

### Defining an adapter

An adapter inherits its program's platforms and can narrow them with `platforms`. It may supply `home`, `nixos` and `darwin`
functions returning native module configuration. Each receives `requests`,
`config`, `pkgs` and `lib`. Home hooks also receive the catalog, and system
hooks receive the managed user's evaluated Home configuration as `home`.
A channel activated explicitly can receive an empty request list.
An optional `validate` function checks the supplier declaration and a
`defaultVersion` string enables per-program version selection for that channel.
The catalog discovers channels when it registers their programs or applies
`extensions.<id>.channels`. Each channel name has one owner. The names
`nix` and `upstream` are reserved. Pass `extraChannels = ["myChannel"];` to
`selectPrograms` to request the channel explicitly.

Program modules that install a Nix package use
`config.providerTools.programs.<id>.nixSelected` to guard that installation.
Shared preferences can still use `enable` to follow the program across channels.

### Declaring the tools a channel uses

A channel lists its owner's exported executable names in `commands`. The
framework resolves each command through the owner's selected supplier and
passes its path in `tools`. Use `requires.<alias>` for an additional command
from another program. For example, this consumer definition provides a
formatting channel using its own tool and a separate Ruff installation.

```nix
{
  id = "formatter";
  group = "development";
  supply.executables = ["fmt"];
  supply.providers.nix = {identifier = "coreutils"; packageOnly = true;};
  channels.format = {
    commands = ["fmt"];
    requires.lint = {program = "ruff"; executable = "ruff";};
    activate = {tools, lib, ...}: ''
      run ${lib.escapeShellArg tools.fmt} --version || exit 1
      run ${lib.escapeShellArg tools.lint} --version || exit 1
    '';
  };
}
```

The resolver starts from enabled programs and explicit channels. For each
requirement it follows the referenced program's effective supplier. Tool-only
programs receive binaries while their user modules, preferences and named files
retain their ordinary selection rules. A program selected directly and through
multiple channels has one installation request. Inventory rows list the
immediate channel names in `requiredBy`. The catalog row's `selectionReason`
records `program`, `group`, or `dependency` according to how it was requested.
A group selection names the group in the same row. A null reason means the
catalog program was not requested.
An individual program disable takes precedence over a tool requirement and
reports the conflict. Missing exports and cycles also fail evaluation.

The registry resolves `tools.<alias>` to an absolute command path. The Nix
adapter uses the selected native package, including its package override.
Other suppliers can implement `executable = { name, supply, config, ... }: …`
to locate commands they install. An adapter's `activate` returns Home Manager
activation shell code and may return an empty string. The framework schedules
this action after the suppliers of its tools. Existing native Home activation
steps can be advertised through `readyAfter = { pkgs, lib, ... }: [ … ];`.
Native system hooks receive the same paths for configuration. Put commands
that need mutable tools in `activate` so the framework can order their execution.

`providerTools.channels.tools.<channel>` shows the resolved paths. The channel contract exposes
`ownerProgram` and the resolved requirements for inspection. Registering a
program makes its channels available. A channel starts when another program
selects it as a supplier or the host requests it explicitly.

The uv-tool and npm-global channels accept exact versions, or `latest` for
initial installation. They expose commands under
`$XDG_DATA_HOME/configs/{uv-tool,npm-global}/bin` and keep their packages
separate from project dependencies and manually installed global tools. Project
lockfiles remain under the project owner's control. [uv tool environments](https://docs.astral.sh/uv/concepts/tools/)
and [npm global installations](https://docs.npmjs.com/cli/v11/configuring-npm/folders/)

## Program-owned files and extensions

A program exposes files under its existing ID. Each file has a local name and
one relative `target.xdg` or `target.home` path. Supply `source` for a file the
program ships. Omit it for a file generated by the program's native Home
Manager module. A definition can also use `target = config: …` for a native
target that moves with configuration, or `when = config: …` for a conditional
file. Native-generated files follow the native enable option. When a program
uses another supplier, files with a declared or host-supplied source can still
be placed independently.

```nix
# In a program definition
files.config = {
  target.xdg = "hello/config";
  source = ./hello.conf;
  mode = "editable";
};
```

The default mode is `symlink`. In `editable` mode activation backs up the
previous contents as a diff against the incoming source and installs a writable
regular file. Both modes use the same resolved source. The host may override
either the source or the mode independently. Changing to `symlink` delegates
placement and existing-file checks to Home Manager.

An extension adds channels, named files, preferences, suppliers and exported executable names to a registered ID. Pass new
program definitions and extensions together to build one catalog for a host.
A duplicate program ID, an unknown extension ID, or a repeated file,
preference, supplier or executable name is an error.

```nix
let
  catalog = configs.lib.mkProgramCatalog [];
  extended = catalog.extend {
    programs = [./programs/hello.nix];
    extensions.hello.files.colors = {
      target.xdg = "hello/colors";
      source = ./colors.conf;
    };
  };
in extended.selectPrograms {
  programs.hello.enable = true;
  programs.hello.files = {
    config.source = ./local.conf;
    colors.mode = "editable";
  };
}
```

The extended catalog's `modules.homeManager.shared` supplies the native
implementation. Use that module together with the result of `selectPrograms`.
The host flake module connects both automatically. The program contract lists
the resulting file names and default modes.

A profile can declare preferences, file choices, a supplier, a version or capture
for a program before another profile selects it. An explicit `enable` overrides
group selection. Tool dependencies receive their requested supplier and version.
User preferences and files take effect on individual or group selection. Calls
to `selectPrograms` can compose across imports. Within a program, each named
preference contributes its settings once in the merged request order. Unknown
IDs, preference names and file names fail validation even in a dormant profile.

## Inspecting the program contract

Each program supplies its own catalog entry. Evaluate a single entry or build
the JSON file for the complete collection from the Unix-like flake directory.

```sh
nix eval --json path:.#lib.contract.programSelection.programs.ghostty
artifact=$(nix build --no-link --print-out-paths path:.#provider-contract)
jq '.programSelection.programs.ghostty' "$artifact"
```

## Capture editable settings

A host opts in per program. Capture includes its active file entries with
`mode = "editable"`. Each captured file needs an existing source in
the host repository. The usual `mkHostFlake` constructor supplies the checkout
source root. Consumers composing Home Manager directly can set
`providerTools.captureRoot` to the host flake source.

```nix
programs.zellij = {
  enable = true;
  capture = true;
  files.config = {
    mode = "editable";
    source = ./files/config.kdl;
  };
};
```

The selected Home generation provides `configs-capture`. In the host flake
checkout run `configs-capture preview`, review the diff, then run
`configs-capture save REVIEW_ID` with the printed ID. The command compares the
generation's source, the live setting and the current checkout. It merges
independent edits and reports conflicts. Save recomputes the preview and
replaces changed sources individually. If a later write fails, review the
checkout and run preview again. Activation only applies the desired settings.
The command and its baseline change with the active generation.

For app-managed state a program may declare a file with `adapter = pkgs: [ ... ];`
in place of a filesystem target. Its module owns application to the native
setting. The framework runs the adapter with one additional argument.
`observe` reads the generation's source document on stdin and emits the
live values of its managed fields as a JSON object. `decode` projects a host
document into the same fields. Each value is one merge unit. `encode` takes
the merged fields and renders a validated host document. All three operations
use stdin and stdout. The framework checks the round trip, detects conflicts,
shows the diff, and owns checkout writes.
Karabiner declares the `karabiner` and `symbolicHotkeys` entries this way.
