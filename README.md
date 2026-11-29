# configs

A personal configuration monorepo with independent Unix-like, native Windows,
and explicitly common domains.

The repository is shared for discovery and history. It is not one
cross-platform build graph:

- Nix is the composition authority for Linux, WSL, NixOS, and macOS.
- Native Windows owns its desired state and must be verifiable on Windows.
- Truly platform-neutral material may live in `common`, but common code is the
  exception rather than the default.

See `docs/policy/architecture.md` for the domain and release model.

The invariants each domain must keep, and how each one is enforced, are
enumerated under `docs/policy/invariants/`. The hooks record every outcome they
produce, refusals included; `tool/configs doctor` shows the count.

## Architecture

Run `just browse` to explore the current checkout in a terminal. Use `/` to
search, Enter to expand an item or jump to a match, and `p` to preview its
source. The tree includes Unix-like modules, Windows desired state, and
repository tools and documentation. Python 3.9 or newer with curses runs the
TUI.

```sh
just browse --query ghostty
just browse --host 'path:/path/to/hosts#homeConfigurations.example'
just browse --tree --query 'Windows Terminal'
```

The optional host view overlays the Unix-like program inventory on the source
tree. The Windows view shows declarations from its manifest.

```text
unixlike
  flake.nix                   flake definition and lock (unixlike/flake.lock)
  payloads.json               the payload declaration
  modules/programs/           individual program definitions and preferences
  modules/environments/       shared environments and session integrations
  provider.nix                publishes the program catalog and environments
  host-api/                   composes final host outputs
  tool/checks/                the Unix-like check suite

windows
  windows/win-env.ps1         the one entry point: check, apply, capture, validate, test, setup-dev, font
  windows/desired/            native manifest and owned payloads
  windows/src/                PowerShell reconciliation engine
  windows/tests/              native Windows tests

common
  common/                     explicit, independently versioned material only
                              (created only when sharing is justified)
```

Windows desired state is declared directly in
`windows/desired/manifest.json`. Its payloads, including the Windows-owned
WezTerm and Zellij copies, live below `windows/desired/files/`. Neither requires
Nix to author, validate, or consume.

## Unix-like hosts

A consumer pins the [Unix-like flake](unixlike/flake.nix) and passes its host
directory to `inputs.configs.lib.mkHostFlake`. Each machine selects profiles.
Profiles choose environments, program groups, individual programs and preferences.
The framework resolves those choices against the machine's catalog and supplies
the target modules and state versions. The consumer owns its accounts, hardware
and activation.

For example, `profiles = ["tools"];` in a machine's `host.nix` selects
`shared/profiles/tools.nix` in the consumer checkout. From that checkout:

```sh
nix run .#host-settings -- catalog example
nix run .#host-settings -- explain example git
```

- [Create a host, compose profiles and build its output](unixlike/host-api/README.md).
- [Define a program, a preference or a supply channel](unixlike/api/README.md).
- [Review compatibility and migration before updating a pin](unixlike/release.json).

## Develop

See [CONTRIBUTING](CONTRIBUTING.md) for clone setup, authoring and verification.
Use `tool/configs help` to list repository operations. For Unix-like work, enter
the pinned tools with `nix develop ./unixlike` or allow the checkout's direnv
environment. Local additions belong in the ignored `.envrc.local`.

Run `just check` from this repository to verify the provider. The suite checks
program selection, a standalone catalog, disposable host flakes and generated
artifacts. Use `just --list` for individual checks and the
[local provider workflow](unixlike/tool/dev-host/README.md) for testing a change
against a consumer. The consumer builds and activates its own host.

## Windows

From native Windows, `windows\win-env.ps1` is the one entry point. Each verb
runs one domain script and returns that script's exit status
unchanged; `win-env.ps1 help` prints the table.

```powershell
.\windows\win-env.ps1 setup-dev    # install the contributor toolchain
.\windows\win-env.ps1 validate     # parse every declared payload
.\windows\win-env.ps1 test         # run the Pester suite
.\windows\win-env.ps1 check        # read-only, is an Apply needed
.\windows\win-env.ps1 font         # print the glyph check
```

Arguments after the verb reach the script unchanged, so `check -Feature
terminal` and `capture -SourceRoot <provider-checkout> -Environment <environment-file> -Unit <id>` mean what the sections
below say, and a command the script refuses ends the run at 1. A verb it does
not know is refused with exit status 64, which no check outcome uses. CI and
the hooks use these same public verbs.

`setup-dev.ps1` installs the contributor toolchain once, from
`windows/toolchain.json`. CI installs from the same declaration, so local
verification and the merge gate agree on the versions. Zellij is not part of it
because the manifest already installs the application itself.

The entry point and bootstrap run under the Windows PowerShell 5.1 a host
already has. `apply` and `check` then run setup under PowerShell 7; the module
and the other management scripts are not generally 5.1-compatible.
`setup-dev` is separate from that bootstrap path: it installs Pester and the
other contributor tools and does not install or reconcile the declared host
packages. When PowerShell 7 cannot load Appx, package detection alone starts a
limited 5.1 child from the inbox system path, without a profile, elevation or
`-AllUsers`. It has a 15-second limit and exchanges only validated UTF-8 JSON;
no compatibility module or persistent session is imported into PowerShell 7.

The checks run without that toolchain. A source whose parser is missing is
reported as unverified rather than failing, and `check-desired-state.ps1` and
`test.ps1` exit 69 to say so, which is why a clone without Lua or Pester can
still push Windows work. CI supplies the missing evidence. A Unix-like home
this repository configures carries Pester itself, so `pre-push` there runs
the suite under the host's own `pwsh` and reports a real result.

`bootstrap.ps1 -Check` has a 69 of its own, and it means something else. Its
summary labels an Appx query for which both routes failed as an
`unavailable observation`, instead of reading it as missing. A
prerequisite this host lacks, WinGet or PowerShell 7, is the other case:
`-Check` reports it as 69 rather than installing anything, and 1 under
`REQUIRE_NATIVE=1`. A selected source this host has no parser for is the
third case. Default terminal delegation below its documented boundary is a
`known support limit`; an unreadable build, revision or Terminal version is an
`unavailable observation`. Both retain the existing unverified evidence rank,
but only the latter is described as undecided. The check exits 69 only when
nothing else drifted, because drift outranks unverified evidence, so a host
with both exits 2 and still names every reason. `REQUIRE_NATIVE=1` turns any
unverified evidence into a failure.
`-Check` never installs or changes anything. Apply is explicit:

```powershell
.\windows\win-env.ps1 apply
```

Apply remains idempotent, preserves first-original-file backups under
`%LOCALAPPDATA%\win-env\backups\original`, and records successful state under
`%LOCALAPPDATA%\win-env\state.json`.

### Feature selection

A host does not have to take the whole manifest. `windows/desired/manifest.json`
declares features, every package and managed file belongs to exactly one of
them, and a host picks how many it deploys:

```powershell
.\windows\win-env.ps1 apply -Minimal              # core only: PowerShell 7 and the managed profile
.\windows\win-env.ps1 apply -Feature terminal     # exactly this set, plus what it declares it needs
.\windows\win-env.ps1 apply -Add powertoys        # union with what this host already applied
.\windows\win-env.ps1 apply -All                  # everything the manifest declares
.\windows\win-env.ps1 check                       # verify the selection this host recorded
```

The features are `core` (required), `font`, `zellij`, `terminal`, `wezterm`,
`powertoys`, and `wsl`. `terminal` requires `font` and `zellij` because it owns
`files/terminal/settings.json` whole, and that file pins the D2Koding face and
launches `zellij.exe` from a profile. Dependencies are resolved and reported
rather than refused:

```text
win-env check summary
  selected: core, font, zellij, terminal
  added by dependency: font, zellij
  not selected: wezterm, powertoys, wsl
```

With no selection argument an applied host keeps the selection it recorded and a
host that has never applied takes everything, so an existing deployment does not
change because selection exists. The selection lives in `state.json`, not in the
repository: the manifest declares what exists, the host records how much of it
it took.

Deselecting stops management. It does not uninstall a package or delete a file
that a previous Apply deployed; removing those is a separate manual decision.

### Host-global WSL settings

The provider does not manage `.wslconfig`. The host owns this file, its
networking policy and any WSL restart. Generation and capture do not modify it.

### Capture a change made in the application

Capture reads supported application settings into version-1 host originals.
SourceRoot identifies a clean provider checkout; Environment names the host
environment declaration. Documents are relative to that declaration. Preview
is the default and `-Save` explicitly writes host originals. It does not edit provider
payloads, create branches, commit, push or open a pull request.

```powershell
.\windows\win-env.ps1 capture -SourceRoot C:\provider -Environment C:\host\environment.json -Unit advancedPaste -Document settings/paste.json
.\windows\win-env.ps1 capture -SourceRoot C:\provider -Environment C:\host\environment.json -Unit advancedPaste -Document settings/paste.json -Save
```

First capture requires an explicit relative Document; later capture may omit it
when the unit already has a connection. Capture never selects features or
enables units.

JsonSubset capture projects only declared object members and takes declared
arrays whole. Unmanaged runtime siblings stay outside the captured desired
state. The supported LocalAppData token is restored; other private values stay
literal host-owned content. Review the preview, save explicitly and regenerate
before Check or Apply. See `windows/examples/README.md` for complete examples.

## Deployment

Unix-like activation and Windows Apply are separate deployments. A common
release deploys nothing; each platform adopts it later through an explicit
change. Domain tags and evidence requirements are defined in
`CONTRIBUTING.md` and `docs/policy/definition-of-done/`.

No activation or Apply is a routine check. Perform either only deliberately on
the matching host.

Each releasing domain owns its version declaration. The
[bounded input patch procedure](docs/development/publication.md#bounded-scheduled-release)
describes automated Unix-like input updates and release recovery.
